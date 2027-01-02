-- meshes.json -> assets/Models.rbxm. lune run tools/models/build
-- Every entry becomes a Model with a "Body" mesh and one sub model per moving piece (Swing, WingL, LegR, ...).
-- Sub models carry the attribute Pivot: the joint they turn around, relative to the floor under the model.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local meshes = serde.decode("json", fs.readFile("tools/models/meshes.json"))
-- Heroes whose one-piece body was split into torso, arms and legs afterwards (segment.luau).
local limbs = serde.decode("json", fs.readFile("tools/models/limbs.json"))
local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3

-- Monsters that have no mesh of their own yet wear one that exists, in other colours. As soon as generate.luau has made
-- the real one, it takes over.
local STAND_INS = {
	Drowner = { "Blobbin", 170, 235, 160 },
	MarshLeaper = { "SkaterCrab", 190, 255, 120 },
	BogBrute = { "Stumpling", 110, 150, 90 },
	MireHydra = { "Grumblestump", 110, 190, 100 },
	MotherMorgath = { "KingMossback", 120, 210, 150 },
	SandWight = { "Husk", 255, 205, 120 },
	ScarabSwarm = { "AshBat", 240, 190, 90 },
	TombGuard = { "FallenKnight", 255, 200, 100 },
	JackalColossus = { "Siegebreaker", 235, 185, 95 },
	Akhemar = { "CrownlessTyrant", 255, 180, 80 },
	Voidspawn = { "SnowLump", 120, 215, 255 },
	RiftStalker = { "Gravehound", 240, 130, 255 },
	Juggernaut = { "IceBrute", 150, 170, 240 },
	AbyssHerald = { "WalrusWarden", 130, 200, 255 },
	Vorathos = { "FrozenAdmiral", 255, 120, 140 },
}
-- Monsters whose own colours are too loud for the world they walk in: the texture is multiplied with this.
local TINTS = {
	Stumpling = { 150, 128, 112 },
	Grumblestump = { 170, 150, 130 },
	-- the desert is the colour of bone: what walks there is dark bronze and cold linen
	SandWight = { 172, 184, 216 },
	TombGuard = { 170, 178, 206 },
}
for id, look in STAND_INS do
	if not meshes["monster/" .. id] then
		meshes["monster/" .. id] = meshes["monster/" .. look[1]]
	else
		STAND_INS[id] = nil
	end
end

local function joint(name)
	if name == "limb" then
		return "LimbR" -- the arm that holds the weapon; ArmR is then the weapon alone
	end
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

local function meshPart(data, name, skinnable, tint)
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
	if tint then
		local surface = Instance.new("SurfaceAppearance")
		surface.ColorMap = data.texture
		surface.Color = Color3.fromRGB(tint[2], tint[3], tint[4])
		surface.Parent = part
	elseif skinnable then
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

-- The torso with the pieces around it. Which arm is which follows from where it is: the names are guesses.
local function assemble(key)
	local pieces = limbs[key]
	if not pieces then
		return meshes[key], false
	end
	local list = {}
	local torso
	for _, piece in pieces do
		if string.find(piece.name, "torso") then
			torso = piece
			table.insert(list, { name = "body", piece = piece })
		end
	end
	for _, piece in pieces do
		local side = if piece.cframe[1] > torso.cframe[1] then "right" else "left"
		if string.find(piece.name, "arm") then
			table.insert(list, { name = if side == "right" then "limb" else "left arm", piece = piece })
		elseif string.find(piece.name, "leg") then
			table.insert(list, { name = side .. " leg", piece = piece })
		end
	end
	for i, item in list do
		local copy = table.clone(item.piece)
		copy.name = item.name
		list[i] = copy
	end
	for _, piece in meshes[key] do
		if joint(piece.name) then
			table.insert(list, piece)
		end
	end
	return list, true
end

-- Arms and wings turn at the inner top edge, legs at the top.
local function pivotOf(kind, part, body, split)
	local size, at = part.Size, part.CFrame.Position
	local top = at.Y + size.Y / 2
	if split and (kind == "ArmL" or kind == "LimbR") then
		-- inside the shoulder
		local side = if at.X > body.CFrame.X then 1 else -1
		return Vector3.new(at.X - side * size.X * 0.3, top - size.Y * 0.18, at.Z)
	end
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
	local calm = TINTS[steps[2]]
	local tint = steps[1] == "monster" and (STAND_INS[steps[2]] or calm and { "", table.unpack(calm) }) or nil
	local model = Instance.new("Model")
	model.Name = steps[#steps]
	local body
	local pieces, isSplit = assemble(key)
	for _, data in pieces do
		if not joint(data.name) then
			local isBody = not body
			local part = meshPart(data, if isBody then "Body" else data.name, skinnable, tint)
			body = body or part
			part.Parent = model
		end
	end
	assert(body, key .. " has no body")
	for _, data in pieces do
		local kind = joint(data.name)
		if kind then
			local sub = Instance.new("Model")
			sub.Name = kind
			local part = meshPart(data, "Mesh", skinnable, tint)
			part.CastShadow = steps[1] == "prop" -- the body of a figure casts enough shadow
			sub:SetAttribute("Pivot", pivotOf(kind, part, body, isSplit))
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
