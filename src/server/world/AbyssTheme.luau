-- The Abyss Gate: the last ground before the end of the world, a torn basalt platform on chains above two colliding
-- storms, violet in the west and cyan in the east.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)
local Rifts = require(script.Parent.AbyssRifts)
local Void = require(script.Parent.AbyssVoid)

local rgb = Color3.fromRGB
local block = Props.block
local origin = CFrame.identity
local BASALT = Enum.Material.Basalt
-- the light of both storms has burned into the stone
local WEST, EAST = rgb(98, 86, 122), rgb(80, 103, 129)
local CYAN, VIOLET = rgb(40, 200, 255), rgb(160, 84, 255)
-- the solid platform, a little wider than the playfield (126 x 72)
local HALF_X, HALF_Z = 132, 78

local Theme = {}

Theme.playerSpawn = { 14, 46 }
Theme.style = {
	ground = EAST,
	groundMaterial = BASALT,
	shoulder = rgb(50, 50, 66),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(84, 88, 110),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(170, 178, 204),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(126, 132, 160),
	kerbAlt = rgb(88, 94, 120),
	kerbMaterial = BASALT,
	padRim = rgb(104, 110, 138),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(154, 162, 192),
	stone = rgb(100, 106, 132),
	gateStone = rgb(40, 42, 58),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(70, 225, 255),
	overgrowth = rgb(66, 66, 86),
	sealRock = "VoidRocks",
	land = {
		seed = 41,
		island = { x = 142, near = 92, far = 114 },
		ground = Enum.Material.Ground,
		west = Enum.Material.Mud,
		dirt = Enum.Material.Asphalt,
		road = Enum.Material.Cobblestone,
		verge = Enum.Material.Asphalt,
		rock = Enum.Material.Rock,
	},
}

function Theme.buildGround(model)
	-- four slabs; the streams north and south of the crystal hide where the two colours meet
	for _, slab in
		{
			{ -HALF_X, 5, -1, WEST },
			{ 5, HALF_X, -1, EAST },
			{ -HALF_X, -5, 1, WEST },
			{ -5, HALF_X, 1, EAST },
		}
	do
		local width = slab[2] - slab[1]
		local ground = block(
			model,
			origin,
			slab[1] + width / 2,
			-9,
			slab[3] * HALF_Z / 2,
			width,
			18,
			HALF_Z,
			slab[4],
			BASALT
		)
		Props.solid(ground).Name = "Ground"
		ground.Transparency = 1 -- the terrain is what you see
	end
	-- nobody falls off the edge of the world
	for _, side in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local wall = block(
			model,
			origin,
			side[1] * HALF_X,
			30,
			side[2] * HALF_Z,
			if side[1] == 0 then HALF_X * 2 else 2,
			80,
			if side[2] == 0 then HALF_Z * 2 else 2,
			EAST
		)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CanCollide = true
		wall.CastShadow = false
	end
end

-- What stands in for a mesh the library does not have yet: { key, scale }.
local STAND_IN = {
	VoidSpire = { "ObsidianSpire", 1.7 },
	VoidCrystals = { "IceSpikes", 1 },
	VoidRocks = { "Rocks", 1 },
	GuardianStatue = { "Statue", 1.6 },
	HelmetPile = { "Rubble", 1 },
	RibArch = { "RuinArch", 1.6 },
	ChainPillar = { "Pillar", 1.3 },
}

local function place(parent, list)
	for _, item in list do
		local cf = Props.at(item[2], item[3], item[4], item[6])
		local other = STAND_IN[item[1]]
		if not Props.mesh(parent, item[1], cf, item[5], item[7]) and other then
			Props.mesh(parent, other[1], cf, item[5] * other[2], item[7])
		end
	end
end

-- A bowl of cold fire at the feet of a guardian or beside the stream.
local function bowl(parent, x, z, scale)
	Props.mesh(parent, "Brazier", Props.at(x, z, x * 7), scale, false)
	local fire = Dressing.fire(parent, Props.at(x, z, 0, 4.2 * scale), 2.4 * scale, 9)
	fire.Color = ColorSequence.new(rgb(190, 250, 255), rgb(20, 130, 255))
end

local function embers(parent, x, color)
	local field = Dressing.hub(parent, CFrame.new(x, 1, 0), Vector3.new(HALF_X, 1, HALF_Z * 2))
	Props.emitter(field, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color:Lerp(rgb(255, 255, 255), 0.5), color),
		Size = NumberSequence.new(0.9, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(5, 8),
		Rate = 6,
		Speed = NumberRange.new(1.5, 4),
		SpreadAngle = Vector2.new(20, 20),
	})
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	Void.below(parent)
	Void.above(parent)
	Props.skyline(parent, rgb(44, 22, 82), rgb(14, 26, 70), 330, 520, -260)
	Void.islands(parent)
	-- the last sanctuary around the crystal
	Props.drum(ctx.ground, origin, 0, -0.03, 0, 44, 0.1, rgb(108, 114, 142), Enum.Material.Cobblestone).CastShadow =
		false
	Rifts.build(ctx)
	Void.gate(parent)
	Void.drift(parent)

	place(parent, {
		-- { key, x, z, yaw, scale, y, shadow }
		{ "VoidSpire", -92, -110, 20, 2.3, -4, false },
		{ "VoidSpire", 94, -110, 130, 2.4, -4, false },
		{ "VoidSpire", -118, -98, 220, 1.6, -8, false },
		{ "VoidSpire", 122, -98, 70, 1.7, -8, false },
		{ "VoidSpire", -152, 6, 40, 1.4, -4, false },
		{ "VoidSpire", 152, -8, 310, 1.4, -4, false },
		{ "GuardianStatue", -66, -90, 180, 1.5, 0, false },
		{ "GuardianStatue", 66, -90, 180, 1.5, 0, false },
		{ "RibArch", -134, -56, 90, 1.5, -1, false },
		{ "RibArch", -146, -56, 90, 1.8, -1, false },
		{ "RibArch", 134, -58, 90, 1.5, -1, false },
		{ "RibArch", 146, -58, 90, 1.8, -1, false },
		{ "RibArch", -134, 58, 90, 1.5, -1, false },
		{ "RibArch", -146, 58, 90, 1.8, -1, false },
		{ "RibArch", 134, 56, 90, 1.5, -1, false },
		{ "RibArch", 146, 56, 90, 1.8, -1, false },
		{ "ChainPillar", -110, -75, 0, 1, 0, false },
		{ "ChainPillar", 110, -75, 90, 1, 0, false },
		{ "ChainPillar", -20, -74, 0, 0.8, 0, false },
		{ "ChainPillar", 20, -74, 200, 0.8, 0, false },
		-- the west lies in ruins, crystals grow in the east
		{ "HelmetPile", -120, 20, 120, 1.2, 0, false },
		{ "HelmetPile", -58, 68, 160, 0.9, 0, false },
		{ "VoidRocks", -124, -22, 40, 1, 0, false },
		{ "VoidRocks", -92, 72, 10, 1, 0, false },
		{ "VoidRocks", -20, 68, 80, 0.9, 0, false },
		{ "VoidCrystals", 122, -20, 20, 1, 0, false },
		{ "VoidCrystals", 122, 24, 200, 0.9, 0, false },
		{ "VoidCrystals", 18, 66, 150, 0.8, 0, false },
		{ "VoidCrystals", 20, -56, 60, 0.7, 0, false },
		{ "VoidCrystals", 58, -72, 0, 0.8, 0, false },
		{ "VoidRocks", 110, -72, 190, 0.8, 0, false },
		-- on the broken ground south of the platform
		{ "HelmetPile", -112, 88, 170, 1.5, -1.6, false },
		{ "VoidCrystals", 116, 90, 40, 1.2, -1.6, false },
		{ "VoidRocks", 26, 88, 70, 1.3, -1.8, false },
	})
	for _, side in { -1, 1 } do
		bowl(parent, side * 52, -84, 1.8)
		bowl(parent, side * 14, -81, 1.3)
		Void.chain(parent, Vector3.new(side * 44, 56, -103), Vector3.new(side * 110, 14, -76), 9, 3.7)
		Void.chain(parent, Vector3.new(side * 128, -5, 78), Vector3.new(side * 206, -46, 132), 7, 5.4)
	end
	Dressing.light(parent, CFrame.new(-70, 8, 0), VIOLET, 60, 0.3)
	Dressing.light(parent, CFrame.new(70, 8, 0), CYAN, 60, 0.7)
	Dressing.light(parent, CFrame.new(-40, 8, 62), VIOLET, 50, 0.25)
	Dressing.light(parent, CFrame.new(40, 8, -62), CYAN, 50, 0.6)
	embers(parent, -HALF_X / 2, VIOLET)
	embers(parent, HALF_X / 2, CYAN)
end

return Theme
