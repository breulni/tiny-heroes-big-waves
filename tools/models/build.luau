-- meshes.json -> assets/Models.rbxm. lune run tools/models/build
-- Every entry becomes a Model with a "Body" mesh and one sub model per moving piece (Swing, WingL, LegR, ...).
-- Sub models carry the attribute Pivot: the joint they turn around, relative to the floor under the model.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local meshes = serde.decode("json", fs.readFile("tools/models/meshes.json"))
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

local function joint(name)
	local side = if string.find(name, "left") then "L" else "R"
	if string.find(name, "wing") then
		return "Wing" .. side
	elseif string.find(name, "leg") then
		return "Leg" .. side
	elseif string.find(name, "arm") then
		return "Arm" .. side
	end
	return nil
end

local function vector(list)
	return Vector3.new(list[1], list[2], list[3])
end

local function meshPart(data, name, skinnable)
	local part = Instance.new("MeshPart")
	part.Name = name
	part.MeshId = data.mesh
	part.TextureID = data.texture
	part.InitialSize = vector(data.meshSize)
	part.Size = vector(data.size)
	part.CFrame = CFrame.new(table.unpack(data.cframe))
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	if skinnable then
		-- Only a SurfaceAppearance can tint a textured mesh. It waits in a folder until a skin needs it.
		local folder = Instance.new("Folder")
		folder.Name = "Skin"
		local surface = Instance.new("SurfaceAppearance")
		surface.ColorMap = data.texture
		surface.Parent = folder
		folder.Parent = part
	end
	return part
end

-- Arms and wings turn at the inner top edge, legs at the top.
local function pivotOf(kind, part, body)
	local size, at = part.Size, part.CFrame.Position
	local top = at.Y + size.Y / 2
	if string.find(kind, "Leg") then
		return Vector3.new(at.X, top - size.Y * 0.1, at.Z)
	end
	local inner = at.X + (if at.X > body.CFrame.X then -1 else 1) * size.X / 2
	if string.find(kind, "Wing") then
		return Vector3.new(inner, at.Y, at.Z)
	end
	local shoulder = body.CFrame.Y + body.Size.Y * 0.25
	return Vector3.new(inner, math.min(top, shoulder), body.CFrame.Z)
end

local root = Instance.new("Folder")
root.Name = "Models"
local count = 0
local keys = {}
for key in meshes do
	table.insert(keys, key)
end
table.sort(keys)
for _, key in keys do
	local parent = root
	local steps = string.split(key, "/")
	for i = 1, #steps - 1 do
		local folder = parent:FindFirstChild(steps[i])
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = steps[i]
			folder.Parent = parent
		end
		parent = folder
	end
	local skinnable = steps[1] == "hero" or steps[1] == "prop"
	local model = Instance.new("Model")
	model.Name = steps[#steps]
	local body
	for _, data in meshes[key] do
		if not joint(data.name) then
			local isBody = not body
			local part = meshPart(data, if isBody then "Body" else data.name, skinnable)
			body = body or part
			part.Parent = model
		end
	end
	assert(body, key .. " has no body")
	for _, data in meshes[key] do
		local kind = joint(data.name)
		if kind then
			local sub = Instance.new("Model")
			sub.Name = kind
			local part = meshPart(data, "Mesh", skinnable)
			sub:SetAttribute("Pivot", pivotOf(kind, part, body))
			part.Parent = sub
			sub.Parent = model
		end
	end
	model.Parent = parent
	count += 1
end
fs.writeDir("assets")
fs.writeFile("assets/Models.rbxm", roblox.serializeModel({ root }))
print(count, "models written")
