-- What a hero wears over the avatar of the player: Gear.wear(character, classId). Works on every avatar, because each
-- piece is measured against the body part it sits on. Used by the server in a run and by the client for pictures.
local Models = require(script.Parent.Parent.Models)

local Gear = {}

local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad

-- piece = { mesh, body part (R15, R6), width compared with that part (nil = own size), place in half sizes of the part, turn }
local SETS = {
	Warrior = {
		{ "Helmet", { "Head" }, 1.5, Vector3.new(0, 0.25, 0) },
		{ "Shoulder", { "LeftUpperArm", "Left Arm" }, 1.65, Vector3.new(-0.2, 0.85, 0), ANG(0, rad(180), 0) },
		{ "Shoulder", { "RightUpperArm", "Right Arm" }, 1.65, Vector3.new(0.2, 0.85, 0) },
		{ "Weapon", { "RightHand", "Right Arm" }, nil, "grip", ANG(rad(118), 0, 0) },
	},
	Ranger = {
		{ "Helmet", { "Head" }, 2.25, Vector3.new(0, 0.35, 0) },
		{ "Shoulder", { "LeftUpperArm", "Left Arm" }, 1.2, Vector3.new(-0.25, 0.6, 0), ANG(0, rad(180), 0) },
		{ "Shoulder", { "RightUpperArm", "Right Arm" }, 1.2, Vector3.new(0.25, 0.6, 0) },
		{ "Back", { "UpperTorso", "Torso" }, 0.72, Vector3.new(0.3, 0.75, 1.9), ANG(0, 0, rad(-24)) },
		{ "Weapon", { "LeftHand", "Left Arm" }, nil, "middle", ANG(rad(-12), 0, 0) },
	},
}
local GRIP = 0.16 -- the hand holds a sword this far up from its end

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
	end
end

function Gear.wear(character: Model, classId: string)
	Gear.remove(character)
	local folder = Instance.new("Folder")
	folder.Name = "HeroGear"
	for _, spec in SETS[classId] or {} do
		local key = `gear/{classId}/{spec[1]}`
		local limb = find(character, spec[2])
		if not limb or not Models.has(key) then
			continue
		end
		local model = Models.clone(key)
		local part = model:FindFirstChild("Body") :: BasePart
		part.Name = spec[1]
		local half, size = limb.Size / 2, part.Size
		if spec[3] then
			part.Size = size * (math.max(limb.Size.X, limb.Size.Z) * spec[3] / math.max(size.X, size.Z))
		end
		local offset
		if type(spec[4]) == "string" then
			-- a hand: the palm is at its lower end
			local low = if limb.Name == "Right Arm" or limb.Name == "Left Arm"
				then -half.Y * 0.9
				else -half.Y * 0.4
			local up = if spec[4] == "grip" then -part.Size.Y * (0.5 - GRIP) else 0 -- its point is down in the mesh
			offset = CF(0, low, 0) * spec[5] * CF(0, up, 0)
		else
			offset = CF(spec[4] * half) * (spec[5] or CFrame.identity)
		end
		part.Anchored = false
		part.CFrame = limb.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = limb, part
		weld.Parent = part
		part.Parent = folder
		model:Destroy()
	end
	if folder:FindFirstChild("Helmet") then
		hideHats(character, true)
	end
	folder.Parent = character
end

return Gear
