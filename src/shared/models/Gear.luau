-- What a hero wears over the avatar of the player: Gear.wear(character, classId, look?), look = { weapon = lookId, armor = lookId }. Works on every avatar, because each
-- piece is measured against the body part it sits on. Used by the server in a run and by the client for pictures.
local Shared = script.Parent.Parent
local Finishes = require(Shared.config.Finishes)
local Items = require(Shared.config.Items)
local Looks = require(Shared.config.Looks)
local Models = require(Shared.Models)
local Extras = require(script.Parent.Extras)
local Smith = require(script.Parent.Smith)
local Underlayer = require(script.Parent.Underlayer)
local Weapons = require(script.Parent.Weapons)

local Gear = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad

-- piece = { mesh, body part (R15, R6), width compared with that part (nil = own size), place in half sizes of the part, turn }
-- A width per axis makes a piece that closes around the part, whatever the build of the avatar.
-- cloth = the underlayer between the plates
local CLOTH = {
	Warrior = Color3.fromRGB(46, 42, 50),
	Paladin = Color3.fromRGB(96, 84, 70),
	Mage = Color3.fromRGB(58, 66, 140),
	Ranger = Color3.fromRGB(50, 54, 40),
}
-- the cape shows from far above who you are
local CAPES = {
	Warrior = Color3.fromRGB(210, 40, 30),
	Paladin = Color3.fromRGB(240, 190, 80),
	Mage = Color3.fromRGB(70, 90, 230),
	Ranger = Color3.fromRGB(70, 160, 70),
}
local BODY = {
	{ "Cuirass", { "UpperTorso", "Torso" }, V3(1.5, 1.5, 1.5), Vector3.new(0, -0.22, 0) },
	{ "Cape", { "UpperTorso", "Torso" }, V3(1.5, 2.5, 1.35), Vector3.new(0, -1.3, 0.75), ANG(rad(12), 0, 0) },
	{ "Belt", { "LowerTorso" }, V3(1.3, 3.1, 1.6), Vector3.new(0, -0.9, 0) },
	{ "Bracer", { "LeftLowerArm" }, V3(1.45, 1.15, 1.45), Vector3.new(0, 0.05, 0) },
	{ "Bracer", { "RightLowerArm" }, V3(1.45, 1.15, 1.45), Vector3.new(0, 0.05, 0) },
	{ "Boot", { "LeftLowerLeg" }, V3(1.45, 1.42, 1.75), Vector3.new(0, -0.3, -0.12) },
	{ "Boot", { "RightLowerLeg" }, V3(1.45, 1.42, 1.75), Vector3.new(0, -0.3, -0.12) },
}
local PLATE = {
	{ "Helmet", { "Head" }, 1.5, Vector3.new(0, 0.25, 0) },
	{ "Shoulder", { "LeftUpperArm", "Left Arm" }, 1.65, Vector3.new(-0.2, 0.85, 0), ANG(0, rad(180), 0) },
	{ "Shoulder", { "RightUpperArm", "Right Arm" }, 1.65, Vector3.new(0.2, 0.85, 0) },
	{ "Weapon", { "RightHand", "Right Arm" }, nil, "grip", ANG(rad(118), 0, 0) },
}
local SETS = {
	Warrior = PLATE,
	Paladin = PLATE,
	Mage = {
		{ "Weapon", { "RightHand", "Right Arm" }, nil, "grip", ANG(rad(168), 0, 0) },
	},
	Ranger = {
		{ "Helmet", { "Head" }, 2.25, Vector3.new(0, 0.35, 0) },
		{ "Shoulder", { "LeftUpperArm", "Left Arm" }, 1.2, Vector3.new(-0.25, 0.6, 0), ANG(0, rad(180), 0) },
		{ "Shoulder", { "RightUpperArm", "Right Arm" }, 1.2, Vector3.new(0.25, 0.6, 0) },
		{ "Back", { "UpperTorso", "Torso" }, 0.72, Vector3.new(0.3, 0.75, 1.9), ANG(0, 0, rad(-24)) },
		{ "Weapon", { "LeftHand", "Left Arm" }, nil, "middle", ANG(rad(-12), 0, 0) },
	},
}
-- Classes without meshes of their own wear these: the finish of the standard outfit, a drawn weapon and extras that are
-- always there, whatever the armor.
local STANDARD = {
	Paladin = { shape = "hammer", finish = "holy", extras = { "shield" } },
	Mage = { shape = "orb", finish = "arcane", extras = { "hat", "robe" } },
}
local BROAD = { Cuirass = true, Cape = true, Helmet = true } -- the pieces that cast a shadow
local GRIP = 0.16 -- the hand holds a sword this far up from its end

-- how much of the finish covers the original armor (0 = nothing)
local COVER = 0.92
local WEAPON_SIZE = { Warrior = 0.88, Paladin = 0.8, Mage = 0.95, Ranger = 0.8 }

local function find(character: Model, names): BasePart?
	for _, name in names do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

-- Hair and hats would stick through the helmet. They come back when the helmet goes off.
local function hideHats(character: Model, hidden: boolean)
	for _, item in character:GetChildren() do
		local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
		local attachment = handle and handle:FindFirstChildOfClass("Attachment")
		local name = attachment and attachment.Name
		if name == "HatAttachment" or name == "HairAttachment" then
			(handle :: BasePart).Transparency = if hidden then 1 else 0
		end
	end
end

function Gear.remove(character: Model)
	local old = character:FindFirstChild("HeroGear")
	if old then
		old:Destroy()
		hideHats(character, false)
		Underlayer.off(character)
	end
end

local function weld(limb: BasePart, part: BasePart, folder: Instance)
	part.Anchored = false
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = limb, part
	joint.Parent = part
	part.Parent = folder
end

-- A MeshPart shows its texture as it is. The same mesh as a SpecialMesh can be tinted, also in a picture of a menu.
local function tinted(part: MeshPart, color: Color3): BasePart
	local copy = Instance.new("Part")
	copy.Name, copy.Size, copy.CFrame = part.Name, part.Size, part.CFrame
	copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.Massless = false, false, false, true
	copy.CastShadow = part.CastShadow
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId, mesh.TextureId = part.MeshId, part.TextureID
	mesh.Scale = part.Size / part.MeshSize
	-- the texture is dark and grey: a deeper colour and more light than the finish itself
	local most = math.max(color.R, color.G, color.B, 0.01)
	local light = 0.95 + most * 0.95
	local function channel(value: number): number
		return (1 - COVER + COVER * (value / most) ^ 1.3) * light
	end
	mesh.VertexColor = V3(channel(color.R), channel(color.G), channel(color.B))
	mesh.Parent = copy
	return copy
end

local function look(id: any, classId: string, slot: string)
	local def = type(id) == "string" and (Looks.defs[id] or Items.defs[id]) or nil
	return if def and def.class == classId and def.slot == slot then def else nil
end

-- Where the palm is, seen from the hand (or from the whole arm of a blocky avatar).
local function palm(limb: BasePart): number
	local arm = limb.Name == "Right Arm" or limb.Name == "Left Arm"
	return -limb.Size.Y / 2 * (if arm then 0.9 else 0.4)
end

local function wearWeapon(character: Model, classId: string, spec, def, folder: Instance)
	local limb = find(character, spec[2])
	if not limb then
		return
	end
	local model = Weapons.build(def.shape, def.finish)
	model.WorldPivot = CFrame.identity
	model:ScaleTo(WEAPON_SIZE[classId])
	-- a drawn blade points up, the one of the standard sword down
	local turn = if spec[4] == "grip" then spec[5] * ANG(rad(180), 0, 0) else spec[5]
	local hand = limb.CFrame * CF(0, palm(limb), 0) * turn
	local group = Instance.new("Model")
	group.Name = "Weapon"
	for _, part in model:GetChildren() do
		(part :: BasePart).CFrame = hand * (part :: BasePart).CFrame
		weld(limb, part :: BasePart, group)
	end
	group.Parent = folder
	model:Destroy()
end

local function wearExtras(character: Model, finish, extras: { string }, folder: Instance)
	for _, name in extras do
		local extra = Extras.list[name]
		for index, names in extra[1] do
			local limb = find(character, names)
			if limb then
				local smith = Smith.new(finish, name)
				extra[3](smith, finish, if index == 1 then -1 else 1)
				local model = smith.model
				model.WorldPivot = CFrame.identity
				model:ScaleTo(math.max(limb.Size.X, limb.Size.Z) / extra[2])
				for _, part in model:GetChildren() do
					(part :: BasePart).CFrame = limb.CFrame * (part :: BasePart).CFrame
					weld(limb, part :: BasePart, folder)
				end
				model:Destroy()
			end
		end
	end
end

function Gear.wear(character: Model, classId: string, worn: { weapon: string?, armor: string? }?)
	Gear.remove(character)
	local folder = Instance.new("Folder")
	folder.Name = "HeroGear"
	local weapon = look(worn and worn.weapon, classId, "weapon")
	local armor = look(worn and worn.armor, classId, "armor")
	local standard = STANDARD[classId]
	local tint = armor or standard
	local pieces = table.clone(SETS[classId] or {})
	table.move(BODY, 1, #BODY, #pieces + 1, pieces)
	for _, spec in pieces do
		if spec[1] == "Weapon" and (weapon or standard) then
			wearWeapon(character, classId, spec, weapon or standard, folder)
			continue
		end
		local key = `gear/{if standard then "Warrior" else classId}/{spec[1]}`
		if not Models.has(key) then
			key = `gear/Warrior/{spec[1]}`
		end
		local limb = find(character, spec[2])
		if not limb or not Models.has(key) then
			continue
		end
		local model = Models.clone(key)
		local part = model:FindFirstChild("Body") :: BasePart
		part.Name = spec[1]
		local half, size = limb.Size / 2, part.Size
		if typeof(spec[3]) == "Vector3" then
			part.Size = limb.Size * spec[3]
		elseif spec[3] then
			part.Size = size * (math.max(limb.Size.X, limb.Size.Z) * spec[3] / math.max(size.X, size.Z))
		end
		local offset
		if type(spec[4]) == "string" then
			local up = if spec[4] == "grip" then -part.Size.Y * (0.5 - GRIP) else 0 -- its point is down in the mesh
			offset = CF(0, palm(limb), 0) * spec[5] * CF(0, up, 0)
		else
			offset = CF(spec[4] * half) * (spec[5] or CFrame.identity)
		end
		part.CFrame = limb.CFrame * offset
		if spec[1] == "Cape" then
			part = tinted(part :: MeshPart, CAPES[classId])
		elseif tint and spec[1] ~= "Weapon" then
			local finish = Finishes[tint.finish]
			part = tinted(part :: MeshPart, finish.armor or finish.metal)
		end
		part.CastShadow = BROAD[spec[1]] == true
		weld(limb, part, folder)
		model:Destroy()
	end
	if standard then
		wearExtras(character, Finishes[(armor or standard).finish], standard.extras, folder)
	end
	if armor then
		wearExtras(character, Finishes[armor.finish], armor.extras, folder)
	end
	if folder:FindFirstChild("Helmet") or classId == "Mage" then
		hideHats(character, true)
	end
	Underlayer.on(character, CLOTH[classId])
	folder.Parent = character
end

-- A dark mannequin in one armor, for a small picture. id = nil is the standard armor.
function Gear.sample(classId: string, id: string?): Model
	local model = Instance.new("Model")
	for name, spec in
		{
			Head = { V3(1.2, 1.2, 1.2), V3(0, 1.4, 0) },
			UpperTorso = { V3(2, 1.6, 1), V3(0, 0, 0) },
			LeftUpperArm = { V3(1, 1.2, 1), V3(-1.5, 0.2, 0) },
			RightUpperArm = { V3(1, 1.2, 1), V3(1.5, 0.2, 0) },
			LeftLowerArm = { V3(1, 1, 1), V3(-1.5, -0.6, 0) },
		}
	do
		local part = Instance.new("Part")
		part.Name, part.Size, part.Position = name, spec[1], spec[2]
		part.Color = Color3.fromRGB(44, 42, 52)
		part.Anchored = true
		part.Parent = model
	end
	Gear.wear(model, classId, { armor = id })
	return model
end

-- A weapon standing on its own, for a small picture. id = nil is the standard weapon.
function Gear.weapon(classId: string, id: string?): Model?
	local def = look(id, classId, "weapon") or STANDARD[classId]
	if def then
		return Weapons.build(def.shape, def.finish)
	end
	local key = `gear/{classId}/Weapon`
	return if Models.has(key) then Models.clone(key) else nil
end

return Gear
