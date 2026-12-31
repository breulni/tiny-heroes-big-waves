-- Generates every model in manifest.luau that meshes.json does not have yet, several at once.
-- lune run tools/models/generate <bridge dir> [workers] [only patterns, comma separated]
-- Any refusal by the moderation ends the run and leaves a stop file; remove it only after finding out why.
-- Refused within a few seconds: only the text, nothing was made. Rewrite it honestly, never try the same text again.
-- Refused later: the picture itself. That blocked the whole account on 30 December 2026: stop and ask the owner.
-- The bridge is a small relay to the Studio MCP server; meshes are uploaded to the account that is logged in there.
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local task = require("@lune/task")
local manifest = require("./manifest")
local safety = require("./safety")

local bridge, workers, only = process.args[1], tonumber(process.args[2] or "6"), process.args[3] or ""
local FILE = "tools/models/meshes.json"
local meshes = if fs.isFile(FILE) then serde.decode("json", fs.readFile(FILE)) else {}

local STOP = "tools/models/STOPPED.txt"
assert(not fs.isFile(STOP), "The moderation refused something, read " .. STOP)
local stopped = false

local serial = 0
local function send(tool, arguments)
	if stopped then
		return nil, "stopped"
	end
	serial += 1
	local name = `gen_{math.floor(os.clock() * 1e6)}_{serial}.json`
	local studio = string.match(fs.readFile(bridge .. "/call.luau"), 'args%.studio_id = "([^"]+)"')
	arguments.studio_id = studio
	fs.writeFile(
		`{bridge}/in/{name}.t`,
		serde.encode("json", { params = { name = tool, arguments = arguments } })
	)
	fs.move(`{bridge}/in/{name}.t`, `{bridge}/in/{name}`)
	local from = os.clock()
	while not fs.isFile(`{bridge}/out/{name}`) do
		task.wait(0.2)
		if os.clock() - from > 600 then
			return nil, "timeout"
		end
	end
	local reply = serde.decode("json", fs.readFile(`{bridge}/out/{name}`))
	fs.removeFile(`{bridge}/out/{name}`)
	if reply.error or reply.result.isError then
		return nil, serde.encode("json", reply.error or reply.result.content)
	end
	return reply.result
end

-- Somebody may be play testing in the same window; then the edit side is away for a while.
local function call(tool, arguments)
	for _ = 1, 60 do
		local result, problem = send(tool, arguments)
		local away = problem
			and (string.find(problem, "Play mode") or string.find(problem, "from the server"))
		if result or not away then
			return result, problem
		end
		task.wait(5)
	end
	return nil, "play mode for too long"
end

-- Reads the meshes of the model that carries the tag of this generation, relative to its floor centre.
local READ = [[
local model = game:GetService("CollectionService"):GetTagged("TAG")[1]
assert(model, "no model")
local center, size = model:GetBoundingBox()
local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
local parts = {}
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local half = part.Size / 2
		low, high = low:Min(part.Position - half), high:Max(part.Position + half)
	end
end
local floor = CFrame.new((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local surface = part:FindFirstChildOfClass("SurfaceAppearance")
		table.insert(parts, {
			name = if part.Parent == model then "body" else part.Parent.Name,
			mesh = part.MeshId,
			texture = if surface then surface.ColorMap else part.TextureID,
			meshSize = { part.MeshSize.X, part.MeshSize.Y, part.MeshSize.Z },
			size = { part.Size.X, part.Size.Y, part.Size.Z },
			cframe = { floor:ToObjectSpace(part.CFrame):GetComponents() },
		})
	end
end
model.Name = "KEY"
local shelf = game:GetService("ServerStorage"):FindFirstChild("Generated") or Instance.new("Folder")
shelf.Name = "Generated"
shelf.Parent = game:GetService("ServerStorage")
model.Parent = shelf
return game:GetService("HttpService"):JSONEncode(parts)
]]

local function wanted(key)
	for _, pattern in string.split(only, ",") do
		if string.find(key, pattern) then
			return true
		end
	end
	return false
end

local queue = {}
for key in manifest do
	if not meshes[key] and wanted(key) then
		table.insert(queue, key)
	end
end
table.sort(queue)
print(#queue, "to generate")

local function make(key)
	local prompt, size, triangles, parts = table.unpack(manifest[key], 1, 4)
	local risky = safety(prompt)
	if risky then
		return "not sent, risky word: " .. risky
	end
	local result, problem = call("generate_mesh", {
		textPrompt = prompt,
		maxTriangles = triangles,
		size = { x = size[1], y = size[2], z = size[3] },
		segmentation = if parts then "explicit" else "none",
		partNames = if parts then table.concat(parts, ", ") else nil,
	})
	if not result then
		return problem
	end
	local tag = string.match(serde.encode("json", result), "Assistant%-[%x%-]+")
	if not tag then
		return "no tag"
	end
	local code = string.gsub(string.gsub(READ, "TAG", (string.gsub(tag, "%%", "%%%%"))), "KEY", key)
	local read, readProblem = call("execute_luau", { datamodel_type = "Edit", code = code })
	if not read then
		return readProblem
	end
	local data = string.match(read.content[1].text, "%[.*%]")
	local ok, decoded = pcall(serde.decode, "json", data or "")
	if not ok or #decoded == 0 then
		return "unreadable"
	end
	meshes[key] = decoded
	fs.writeFile(FILE, serde.encode("json", meshes, true))
	return nil
end

local running = 0
for _ = 1, workers do
	running += 1
	task.spawn(function()
		while #queue > 0 do
			local key = table.remove(queue, 1) :: string
			local from = os.clock()
			local problem = make(key)
			local lower = string.lower(problem or "")
			if string.find(lower, "moderat") or string.find(lower, "403") then
				local seconds = math.floor(os.clock() - from)
				queue = {}
				stopped = seconds > 5 -- what is already being made may finish when only a text was refused
				fs.writeFile(STOP, `{key} after {seconds} seconds: {problem}\n`)
			end
			if problem and string.find(problem, "Rate limit") then
				table.insert(queue, 1, key)
				print("rate limit, waiting", key)
				task.wait(30)
				continue
			end
			print(
				if problem then "FAIL" else "ok",
				key,
				math.floor(os.clock() - from),
				problem and string.sub(problem, 1, 300) or ""
			)
		end
		running -= 1
	end)
end
while running > 0 do
	task.wait(0.5)
end
