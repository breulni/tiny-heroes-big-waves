-- Builds the model of a monster. It faces -Z and stands on y = 0, with an invisible PrimaryPart "Root".
-- Moving pieces are the sub models LegL, LegR, ArmL, ArmR, WingL and WingR, if the monster has them.
local Shared = script.Parent.Parent
local Monsters = require(Shared.config.Monsters)
local Models = require(Shared.Models)

local MonsterModels = {}

local UNIT = 3.6 -- height of a size 1 monster
-- Beasts on four legs are long, so they stand lower than something upright of the same size.
local LOW = {
	Scamper = 0.85,
	Gravehound = 0.85,
	SkaterCrab = 0.7,
	MagmaShell = 0.8,
	AshBat = 0.9,
}
-- Glow of the eyes and cracks, used for blood, sparks and boss effects.
MonsterModels.COLORS = {
	Blobbin = Color3.fromRGB(140, 220, 90),
	Scamper = Color3.fromRGB(220, 50, 50),
	Stumpling = Color3.fromRGB(255, 140, 50),
	Grumblestump = Color3.fromRGB(150, 200, 70),
	KingMossback = Color3.fromRGB(120, 255, 100),
	SnowLump = Color3.fromRGB(150, 215, 255),
	SkaterCrab = Color3.fromRGB(90, 160, 255),
	IceBrute = Color3.fromRGB(90, 220, 255),
	WalrusWarden = Color3.fromRGB(170, 200, 230),
	FrozenAdmiral = Color3.fromRGB(80, 240, 255),
	CinderBug = Color3.fromRGB(255, 120, 40),
	MagmaShell = Color3.fromRGB(255, 90, 30),
	AshBat = Color3.fromRGB(255, 160, 70),
	LavaGolem = Color3.fromRGB(255, 100, 20),
	QueenIgnara = Color3.fromRGB(255, 70, 50),
	Husk = Color3.fromRGB(180, 110, 255),
	Gravehound = Color3.fromRGB(190, 120, 255),
	FallenKnight = Color3.fromRGB(150, 80, 255),
	Siegebreaker = Color3.fromRGB(170, 100, 255),
	CrownlessTyrant = Color3.fromRGB(200, 90, 255),
}

function MonsterModels.build(monsterId)
	local def = Monsters[monsterId]
	assert(def, "unknown monster " .. tostring(monsterId))
	local model = Models.clone("monster/" .. monsterId)
	local height = UNIT * def.size * (LOW[monsterId] or 1)
	model:ScaleTo(height / Models.height(model))
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = def.boss ~= nil
		end
	end

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one
	root.CFrame = CFrame.identity
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Massless = true
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Height", math.floor(height * 10 + 0.5) / 10)
	return model
end

return MonsterModels
