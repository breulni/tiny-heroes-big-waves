-- Tombs of the Sun Kings: a road of war through a city the desert swallowed. The last light lies on the pyramid,
-- stone kings still sit on their thrones, and between the bends lies what the robbers left behind.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)
local Stage = require(script.Parent.MireStage)

local rgb = Color3.fromRGB
local SAND = Enum.Material.Sand

local Theme = {}

Theme.playerSpawn = { 80, 54 }
Theme.style = {
	ground = rgb(186, 144, 92),
	groundMaterial = SAND,
	shoulder = rgb(150, 112, 72),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(140, 108, 76),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(234, 212, 172),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(206, 176, 128),
	kerbAlt = rgb(158, 126, 88),
	kerbMaterial = Enum.Material.Slate,
	padRim = rgb(110, 92, 76),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(200, 180, 150),
	stone = rgb(176, 146, 104),
	gateStone = rgb(96, 74, 54),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(255, 180, 60),
	overgrowth = rgb(176, 136, 88),
}

local GOLD = rgb(255, 196, 80)
local FIRELIGHT = rgb(255, 140, 50)

local DRY = rgb(255, 214, 160)

-- see Stage:props
local KINDS = {
	Barrels = { radius = 2.2, height = 4 },
	Brazier = { radius = 1.4, height = 4.1 },
	Cart = { radius = 2.6, height = 5 },
	DeadPalm = { radius = 2, height = 12.5 },
	DragonRibs = { radius = 5, height = 9.8 },
	-- the mesh came out short and thick
	Obelisk = { radius = 2.5, height = 15, tall = 1.8 },
	Pyramid = { radius = 21, height = 34 },
	SandRocks = { radius = 3.4, height = 5, other = { "Rubble", 1.4, DRY } },
	Sarcophagus = { radius = 3.6, height = 5, other = { "Chest", 1.5, DRY } },
	SunColossus = { radius = 6, height = 26, tint = rgb(196, 180, 164), other = { "KingStatue", 1.1, DRY } },
	TombColumn = { radius = 2.2, height = 14, tint = rgb(200, 184, 160), other = { "Pillar", 1.25, DRY } },
	TombRuin = { radius = 7, height = 13, other = { "RuinArch", 1.5, DRY } },
}

Theme.props = {
	-- the pyramid and the two kings who guard its stairs
	{ "Pyramid", -14, -101, 0, 1.65, -1 },
	{ "SunColossus", -52, -70, 18, 1.15 },
	{ "SunColossus", 60, -74, -18, 1.15 },
	{ "Obelisk", -34, -64, 0, 1.1 },
	{ "Obelisk", 8, -62, 0, 1.1 },

	-- the temple of the west: a king alone on his throne, fires at his feet
	{ "SunColossus", -98, -4, 40, 1.05 },
	{ "Brazier", -88, 6, 0, 1.5 },
	{ "Brazier", -92, -16, 0, 1.5 },
	{ "Obelisk", -98, 26, 20, 0.8 },
	{ "TombColumn", -78, -8, 0, 0.8 },
	{ "TombColumn", -78, 8, 60, 0.7 },

	-- robbers opened this one
	{ "Sarcophagus", -48, -27, 30, 0.95 },
	{ "Barrels", -57, -25, 0, 1.1 },
	-- the square of columns around the fallen sun
	{ "TombColumn", -22, -24, 0, 0.9 },
	{ "TombColumn", -11, -8, 90, 0.9 },
	{ "TombColumn", -22, -2, 180, 0.7 },
	{ "Obelisk", -16, -14, 0, 0.7 },
	-- a caravan that never came home
	{ "DragonRibs", 14, 46, 24, 1.1, -0.5 },
	{ "Cart", 4, 48, 200, 1.2 },
	{ "Barrels", 22, 44, 40, 1.1 },
	{ "DeadPalm", 12, 60, 0, 1.1 },

	{ "Sarcophagus", 60, -17, -20, 0.9 },
	{ "TombRuin", 48, 24, 12, 0.8, -0.8 },
	{ "SandRocks", -60, 40, 0, 1.1 },
	{ "TombColumn", -56, 58, 30, 0.8 },

	-- the edges
	{ "TombRuin", 106, -34, 80, 1.3, -1 },
	{ "TombRuin", 104, -62, -30, 1.4, -1 },
	{ "TombRuin", -92, -66, 20, 1.4, -1 },
	{ "TombRuin", -118, 20, -70, 1.3, -1 },
	{ "DeadPalm", 112, 14, 0, 1.3 },
	{ "DeadPalm", 108, 60, 90, 1.2 },
	{ "DeadPalm", -108, 66, 40, 1.3 },
	{ "Brazier", 90, 48, 0, 1.4 },
	{ "Brazier", 106, 28, 0, 1.4 },
	{ "SandRocks", 114, 40, 60, 1.5 },
	{ "SandRocks", -36, 66, 60, 1.3 },
}

-- What still shows of the paving of the old city: { x, z, width, depth, yaw }
local PAVING = {
	{ -92, -4, 30, 46, 6 },
	{ -15, -12, 26, 32, -5 },
	{ 48, 24, 22, 20, 8 },
	{ -14, -72, 70, 16, 0 },
}

-- A dune: one part that a mesh stretches into a long smooth hill. Most of it is under the ground, so its foot is
-- gentle and it flows out of the sand.
local function dune(ctx, x, z, yaw, length, height, depth, color)
	local size = Vector3.new(length, height * 6, depth)
	local hill = Props.part(ctx.parent, size, Props.at(x, z, yaw, -height * 2), color, SAND)
	hill.CastShadow = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = hill
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	local stage = Stage.new(ctx, Vector3.new(230, 14, 140), 8)
	Props.skyline(parent, rgb(236, 172, 98), rgb(196, 112, 84), 230, 560)

	for i, p in PAVING do
		local cf = Props.at(p[1], p[2], p[5])
		local y = 0.012 + i * 0.002 - 0.1
		local floor = Props.block(
			ctx.ground,
			cf,
			0,
			y,
			0,
			p[3],
			0.2,
			p[4],
			rgb(168, 134, 94),
			Enum.Material.Cobblestone
		)
		floor.CastShadow = false
	end
	stage:props(KINDS, Theme.props)

	-- what is left of the houses along the road
	for _, w in { { 98, 62, -18, 12 }, { -18, 72, 8, 12 } } do
		Dressing.wall(ctx, w[1], w[2], w[3], w[4], rgb(196, 160, 112))
	end

	-- wind: long pale drifts, darker hollows, and red earth where the road was dug out
	local pale, hollow, clay = rgb(255, 222, 164), rgb(112, 74, 46), rgb(168, 88, 48)
	for _, s in
		{
			{ -84, -20, 60, 20, 24, pale },
			{ -92, 18, 50, 24, 20, hollow },
			{ -48, -24, 34, 28, 0, clay },
			{ -48, -2, 70, 16, 6, hollow },
			{ -56, 30, 34, 30, 0, pale },
			{ -16, -14, 40, 30, 20, hollow },
			{ -12, 26, 24, 40, 80, pale },
			{ -22, 56, 60, 22, -6, clay },
			{ 14, 46, 50, 34, 10, hollow },
			{ 14, 4, 50, 18, -4, pale },
			{ 14, -26, 20, 40, 88, clay },
			{ 48, 26, 40, 30, 12, pale },
			{ 60, -22, 34, 40, 0, clay },
			{ 100, -30, 34, 60, 80, hollow },
			{ 60, -58, 80, 20, 4, pale },
			{ 88, 54, 60, 26, -8, hollow },
			{ -40, -58, 90, 18, -4, hollow },
			{ 88, 20, 26, 30, 0, clay },
			{ 0, 78, 240, 40, 2, pale },
		}
	do
		stage:stain(s[1], s[2], s[3], s[4], s[5], s[6], 0)
	end

	-- fire at the feet of the kings
	for _, b in { { -88, 6, 1.5 }, { -92, -16, 1.5 }, { 90, 48, 1.4 }, { 106, 28, 1.4 } } do
		stage:stain(b[1], b[2], 22, 20, 0, FIRELIGHT, 0.72, 1.2)
		stage:fire(b[1], 3.9 * b[3], b[2], 3, 9, rgb(255, 196, 96), rgb(255, 70, 20))
	end
	stage:light(-90, 9, -4, FIRELIGHT, 26, 0.9)
	stage:light(90, 9, 48, FIRELIGHT, 16, 0.8)
	-- what the robbers woke
	for _, g in { { -48, -28 }, { 60, -19 } } do
		stage:stain(g[1], g[2], 20, 18, 0, GOLD, 0.66, 1.2)
		stage:light(g[1], 5, g[2] + 1, GOLD, 14, 1.1)
	end
	stage:stain(-14, -64, 44, 20, 0, GOLD, 0.75, 1.1)

	for _, d in
		{
			{ -157, -24, 80, 190, 15, 110 },
			{ -100, 122, 14, 220, 12, 110 },
			{ 158, 0, 96, 210, 16, 120 },
			{ 84, -112, -8, 200, 13, 90 },
			{ 70, 122, -8, 230, 10, 110 },
		}
	do
		dune(ctx, d[1], d[2], d[3], d[4], d[5], d[6], rgb(196, 152, 98))
	end

	-- older pyramids and dune crests stand against the evening
	stage.sun = Vector3.new(-0.5, 0, -0.85)
	local lit, shade = rgb(232, 176, 110), rgb(150, 98, 72)
	stage:peak(-210, -270, 150, 96, lit, shade, 0.08)
	stage:peak(
		170,
		-300,
		190,
		120,
		lit:Lerp(rgb(236, 172, 98), 0.4),
		shade:Lerp(rgb(236, 172, 98), 0.35),
		0.08
	)
	stage:peak(300, -190, 110, 70, lit, shade, 0.08)
	local rng = Random.new(6)
	for i = 1, 18 do
		local angle = (i + rng:NextNumber(-0.3, 0.3)) / 18 * math.pi * 2
		local away = rng:NextNumber(190, 300)
		local blend = (away - 190) / 160
		local haze = rgb(236, 172, 98)
		stage:peak(
			math.cos(angle) * away * 1.1,
			math.sin(angle) * away,
			rng:NextNumber(170, 260),
			rng:NextNumber(18, 34) + blend * 14,
			rgb(208, 156, 100):Lerp(haze, blend),
			rgb(146, 98, 70):Lerp(haze, blend * 0.8),
			rng:NextNumber(-0.25, 0.25)
		)
	end

	-- blown sand
	for _, v in
		{
			{ -70, 2, -56, 160, 26, 5, 0.72, 0.16 },
			{ 60, 2, 64, 170, 26, -4, 0.72, 0.14 },
			{ 0, 4, -120, 300, 50, 3, 0.62, 0.1 },
			{ -100, 2, 20, 90, 30, 12, 0.76, 0.18 },
		}
	do
		stage:veil(v[1], v[2], v[3], v[4], v[5], v[6], rgb(255, 220, 160), v[7], -v[8])
	end
	stage:emitter(nil, {
		Texture = Stage.SPARK,
		Color = ColorSequence.new(rgb(255, 226, 160), rgb(255, 190, 110)),
		Size = NumberSequence.new(0.5, 0.2),
		LightEmission = 0.7,
		LightInfluence = 0,
		Lifetime = NumberRange.new(3, 5),
		Rate = 22,
		Speed = NumberRange.new(9, 14),
		SpreadAngle = Vector2.new(12, 12),
		EmissionDirection = Enum.NormalId.Right,
	})
end

return Theme
