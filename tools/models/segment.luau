-- Splits the one-piece body of every hero into torso, arms and legs, so it can really move. Stores the pieces in
-- limbs.json; build.luau uses them instead of the whole body. Leave a key out of limbs.json to keep the body whole.
-- lune run tools/models/segment <bridge dir> [workers] [only pattern] [parts, comma separated]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local task = require("@lune/task")

local bridge, workers, only = process.args[1], tonumber(process.args[2] or "2"), process.args[3] or "hero/"
local parts = string.split(process.args[4] or "torso with head,left arm,right arm,left leg,right leg", ",")
local FILE = "tools/models/limbs.json"
local limbs = if fs.isFile(FILE) then serde.decode("json", fs.readFile(FILE)) else {}
local meshes = serde.decode("json", fs.readFile("tools/models/meshes.json"))

local serial = 0
local function send(tool, arguments)
	serial += 1
	local name = `seg_{math.floor(os.clock() * 1e6)}_{serial}.json`
	arguments.studio_id = string.match(fs.readFile(bridge .. "/call.luau"), 'args%.studio_id = "([^"]+)"')
	local text = serde.encode("json", { params = { name = tool, arguments = arguments } })
	fs.writeFile(`{bridge}/in/{name}.t`, text)
	fs.move(`{bridge}/in/{name}.t`, `{bridge}/in/{name}`)
	local from = os.clock()
	while not fs.isFile(`{bridge}/out/{name}`) do
		task.wait(0.2)
		if os.clock() - from > 400 then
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
	for _ = 1, 40 do
		local result, problem = send(tool, arguments)
		if
			result
			or not (string.find(problem or "", "Play mode") or string.find(problem or "", "from the server"))
		then
			return result, problem
		end
		task.wait(5)
	end
	return nil, "play mode for too long"
end

local PLACE = [[
local folder = workspace:FindFirstChild("Segment") or Instance.new("Folder")
folder.Name = "Segment"
folder.Parent = workspace
local old = folder:FindFirstChild("NAME")
if old then
	old:Destroy()
end
local source = game.ReplicatedStorage.Models.hero["HERO"]["FORM"]
local model = Instance.new("Model")
model.Name = "NAME"
local body = source.Body:Clone()
body.CFrame += Vector3.new(ATX, 0, 3000)
body.Parent = model
model.Parent = folder
return "placed"
]]
local READ = [[
local model = workspace.Segment["NAME"]
local floor = CFrame.new(ATX, 0, 3000)
local list = {}
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") and part.Name ~= "Body" then
		local surface = part:FindFirstChildOfClass("SurfaceAppearance")
		table.insert(list, {
			name = part.Name,
			mesh = part.MeshId,
			texture = if surface then surface.ColorMap else part.TextureID,
			meshSize = { part.MeshSize.X, part.MeshSize.Y, part.MeshSize.Z },
			size = { part.Size.X, part.Size.Y, part.Size.Z },
			cframe = { floor:ToObjectSpace(part.CFrame):GetComponents() },
		})
	end
end
if #list > 0 then
	model:Destroy()
end
return game:GetService("HttpService"):JSONEncode(list)
]]

local queue = {}
for key in meshes do
	if string.find(key, "^hero/") and string.find(key, only) and not limbs[key] then
		table.insert(queue, key)
	end
end
table.sort(queue)
print(#queue, "to split")

local function split(key, slot)
	local _, hero, form = table.unpack(string.split(key, "/"))
	local name = hero .. form
	local function fill(code)
		code = string.gsub(string.gsub(code, "NAME", name), "ATX", tostring(slot * 40))
		return (string.gsub(string.gsub(code, "HERO", hero), "FORM", form))
	end
	local ok, problem = call("execute_luau", { datamodel_type = "Edit", code = fill(PLACE) })
	if not ok then
		return problem
	end
	ok, problem = call("segment_mesh", { instance_path = `Workspace.Segment.{name}.Body`, parts = parts })
	if not ok then
		return problem
	end
	for _ = 1, 12 do
		local read, readProblem = call("execute_luau", { datamodel_type = "Edit", code = fill(READ) })
		if not read then
			return readProblem
		end
		local data = string.match(read.content[1].text, "%[.*%]")
		local fine, decoded = pcall(serde.decode, "json", data or "")
		if fine and #decoded > 0 then
			limbs[key] = decoded
			fs.writeFile(FILE, serde.encode("json", limbs, true))
			return nil
		end
		task.wait(5)
	end
	return "no pieces came back"
end

local running = 0
for slot = 1, workers do
	running += 1
	task.spawn(function()
		while #queue > 0 do
			local key = table.remove(queue, 1) :: string
			local from = os.clock()
			local problem = split(key, slot)
			if problem and string.find(problem, "Rate limit") then
				table.insert(queue, 1, key)
				task.wait(30)
				continue
			end
			local names = {}
			for _, piece in limbs[key] or {} do
				table.insert(names, piece.name)
			end
			print(
				if problem then "FAIL" else "ok",
				key,
				math.floor(os.clock() - from),
				problem and string.sub(problem, 1, 300) or table.concat(names, ", ")
			)
		end
		running -= 1
	end)
end
while running > 0 do
	task.wait(0.5)
end
