-- Dragonfire Pass: a road over lava through the bones of an elder dragon, under the volcano that killed it.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)

local rgb = Color3.fromRGB
local block, drum = Props.block, Props.drum
local BASALT, CRACKED = Enum.Material.Basalt, Enum.Material.CrackedLava
local origin = CFrame.identity

local Theme = {}

Theme.playerSpawn = { 72, 8 }
Theme.style = {
	ground = rgb(92, 80, 80),
	groundMaterial = Enum.Material.Rock,
	shoulder = rgb(104, 82, 72),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(110, 98, 94),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(196, 178, 160),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(156, 142, 136),
	kerbAlt = rgb(118, 106, 104),
	kerbMaterial = Enum.Material.Slate,
	padRim = rgb(122, 112, 114),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(178, 172, 178),
	stone = rgb(120, 114, 122),
	gateStone = rgb(64, 56, 60),
	gateMaterial = BASALT,
	gateGlow = rgb(255, 104, 30),
	overgrowth = rgb(78, 64, 62),
	sealRock = "LavaRocks",
}

local LAVA = rgb(232, 66, 10)
local HOT = rgb(190, 110, 30)
local CRUST = rgb(214, 120, 90)

-- A strip along a smooth curve, flat on the ground. Points are { x, z, tangentX, tangentZ, width }.
local function ribbon(parent, a, b, y, extra, color, texture)
	local holder = Props.part(parent, Vector3.one * 0.2, CFrame.new(a[1], y, a[2]), color)
	holder.Transparency = 1
	local function anchor(point)
		local attachment = Instance.new("Attachment")
		local tangent = Vector3.new(point[3], 0, point[4])
		attachment.Parent = holder
		-- a beam leaves along X and is as wide as Y
		attachment.WorldCFrame = CFrame.fromMatrix(
			Vector3.new(point[1], y, point[2]),
			tangent.Unit,
			tangent.Unit:Cross(Vector3.yAxis)
		)
		return attachment, tangent.Magnitude
	end
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.CurveSize0 = anchor(a)
	beam.Attachment1, beam.CurveSize1 = anchor(b)
	beam.FaceCamera = false
	beam.Segments = 16
	beam.Width0, beam.Width1 = a[5] + extra, b[5] + extra
	beam.Color = ColorSequence.new(color)
	beam.LightInfluence = 0
	beam.LightEmission = 0
	beam.Transparency = NumberSequence.new(0)
	if texture then
		beam.Texture = texture
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 16
		beam.TextureSpeed = 0.1
		beam.LightEmission = 1
	end
	beam.Parent = holder
	return holder
end

-- Lava with a cooled crust along both banks and a bright skin that drifts downstream.
local function river(ctx, points)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		ribbon(ctx.ground, a, b, 0.02, 3, rgb(62, 46, 42))
		ribbon(ctx.ground, a, b, 0.035, 1, rgb(120, 30, 12))
		ribbon(ctx.ground, a, b, 0.05, 0, LAVA)
		ribbon(ctx.ground, a, b, 0.065, -0.4, HOT, "rbxasset://textures/particles/smoke_main.dds")
	end
end

local function crust(ctx, spots)
	for i, p in spots do
		local color = CRUST
		local y = -0.045 + i % 5 * 0.005
		drum(ctx.ground, origin, p[1], y, p[2], p[3], 0.1, color, CRACKED).CastShadow = false
	end
end

local function lavaLight(ctx, x, z)
	local source = block(ctx.ground, origin, x, 5, z, 0.2, 0.2, 0.2, LAVA)
	source.Transparency = 1
	Props.glow(source, rgb(255, 120, 50), 34, 1.3)
end

local function embers(parent)
	Props.weather(parent, 2, Enum.NormalId.Top, {
		Texture = "rbxasset://textures/particles/fire_sparks_main.dds",
		Color = ColorSequence.new(rgb(255, 190, 90), rgb(255, 70, 20)),
		Size = NumberSequence.new(0.7, 0.1),
		LightEmission = 1,
		Lifetime = NumberRange.new(4, 7),
		Rate = 14,
		Speed = NumberRange.new(3, 6),
		SpreadAngle = Vector2.new(35, 35),
		Drag = 0.2,
	})
end

local function smokeAt(parent, x, y, z, color, size, rate)
	local source = block(parent, origin, x, y, z, 1, 1, 1, color)
	source.Transparency = 1
	source.CastShadow = false
	Props.smoke(source, color, size, rate)
end

-- Ridges of black basalt with lava running down close the pass on every side; the volcano looks over them.
local function cliffs(parent)
	for _, c in
		{
			{ -88, -78, 20, 0.75 },
			{ -40, -92, 110, 0.7 },
			{ 4, -82, 200, 0.55 },
			{ 46, -92, 300, 0.75 },
			{ 96, -80, 50, 0.8 },
			{ 128, -34, 160, 0.75 },
			{ 126, 20, 250, 0.7 },
			{ 100, 74, 90, 0.7 },
			{ 52, 88, 30, 0.6 },
			{ 6, 90, 170, 0.6 },
			{ -40, 90, 340, 0.62 },
			{ -92, 80, 60, 0.75 },
			{ -128, 32, 130, 0.75 },
			{ -130, -24, 220, 0.75 },
		}
	do
		Props.mesh(parent, "Volcano", Props.at(c[1], c[2], c[3], -4), c[4], false)
	end
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	cliffs(parent)

	-- the bones: the skull stares at the crossroads, the rib cage trails off to the right
	Props.meshes(parent, {
		{ "DragonSkull", 40, -40, 150, 2.5 },
		{ "DragonRibs", 74, -40, 20, 2.7 },
		{ "ForgeTower", -78, 10, 125, 1.4 },
		{ "Volcano", -34, -190, 180, 1.7, 0, false },
	})
	smokeAt(parent, -34, 84, -190, rgb(96, 74, 74), 20, 2)
	smokeAt(parent, -78, 30, 10, rgb(70, 58, 60), 3, 2)

	-- lava comes down from the volcano, runs under the road and widens into a pool on both sides
	river(ctx, {
		{ -66, -96, 4, 26, 8 },
		{ -56.5, -24, 0, 22, 5.5 },
		{ -56, 18, 0, 16, 11 },
		{ -40, 64, 10, 16, 12 },
	})
	river(ctx, {
		{ 128, -20, -18, 10, 7 },
		{ 86, 12, -14, 9, 6.5 },
		{ 52, 34, -10, 12, 10 },
		{ 34, 70, -4, 14, 11 },
	})
	-- cooled plates that broke off and drift along
	local rng = Random.new(3)
	for _, p in
		{
			{ -57, -44 },
			{ -54, -6 },
			{ -59, 6 },
			{ -53, 14 },
			{ -60, 22 },
			{ -50, 30 },
			{ -53, 38 },
			{ -42, 46 },
			{ 84, 11 },
			{ 72, 20 },
			{ 64, 23 },
			{ 55, 29 },
			{ 50, 40 },
			{ 41, 46 },
		}
	do
		local cf = Props.at(p[1], p[2], rng:NextInteger(0, 359), 0.02)
		local plate = block(
			ctx.ground,
			cf,
			0,
			0,
			0,
			rng:NextNumber(2, 4.4),
			0.24,
			rng:NextNumber(1.6, 3),
			rgb(58, 44, 42),
			BASALT
		)
		plate.CastShadow = false
	end
	-- soot on the ground, and the glow of the lava on its banks
	for _, s in
		{
			{ -8, 4, 34, 28 },
			{ 38, -28, 50, 34 },
			{ -30, -44, 44, 26 },
			{ 8, 42, 60, 26 },
			{ -92, -36, 50, 40 },
			{ 80, 40, 40, 30 },
		}
	do
		Dressing.stain(ctx, s[1], s[2], s[3], s[4], rgb(26, 20, 22), 0.35, s[1] * 3)
	end
	for _, s in { { -56, 20, 44, 62 }, { -57, -42, 28, 44 }, { 60, 28, 62, 40 }, { 100, 4, 50, 30 } } do
		Dressing.stain(ctx, s[1], s[2], s[3], s[4], rgb(255, 84, 24), 0.45)
	end
	lavaLight(ctx, -54, 18)
	lavaLight(ctx, 54, 28)
	crust(ctx, {
		{ -68, 26, 20 },
		{ -44, 34, 18 },
		{ -64, -50, 22 },
		{ 66, 38, 20 },
		{ 42, 38, 16 },
		{ 98, 0, 20 },
	})

	Props.meshes(parent, {
		{ "ObsidianSpire", -22, -46, 30, 1.7 },
		{ "ObsidianSpire", -92, -40, 80, 2.4 },
		{ "ObsidianSpire", -104, -8, 200, 2.2 },
		{ "ObsidianSpire", 104, -8, 130, 2.4 },
		{ "ObsidianSpire", 84, 30, 300, 1.4 },
		{ "ObsidianSpire", -92, 42, 20, 1.7 },
		{ "ObsidianSpire", 100, -52, 220, 2.6 },
		{ "BurntTree", -44, -46, 30, 1.3 },
		{ "BurntTree", -84, -60, 210, 1.6 },
		{ "BurntTree", 86, -14, 100, 1.2 },
		{ "BurntTree", 20, -52, 300, 1.2 },
		{ "BurntTree", 76, 42, 160, 1.1 },
		{ "BurntTree", 0, 44, 60, 1 },
		{ "LavaRocks", -40, 30, 0, 1.2 },
		{ "LavaRocks", -67, 34, 70, 1.6 },
		{ "LavaRocks", -65, -4, 140, 0.9 },
		{ "LavaRocks", -48, -42, 200, 1.1 },
		{ "LavaRocks", -43, 12, 260, 0.7 },
		{ "LavaRocks", 42, 22, 30, 0.8 },
		{ "LavaRocks", 66, 36, 110, 1.5 },
		{ "LavaRocks", 68, 20, 190, 1 },
		{ "LavaRocks", 24, -34, 250, 0.9 },
		{ "LavaRocks", 58, -26, 320, 1 },
		{ "LavaRocks", 36, 44, 10, 1.4 },
		{ "LavaRocks", -20, 42, 90, 1.2 },
		{ "Brazier", 53, -18, 0, 1.3 },
		{ "Brazier", 72, -14, 0, 1.3 },
		{ "Banner", -50, -38, 200, 2 },
		{ "Banner", 17, -44, 160, 2 },
		{ "Banner", -9, -44, 200, 2 },
	})
	embers(parent)
end

return Theme
