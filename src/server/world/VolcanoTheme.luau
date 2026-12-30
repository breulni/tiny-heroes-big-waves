-- Dragonfire Pass: a road over lava through the bones of an elder dragon, under the volcano that killed it.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)

local rgb = Color3.fromRGB
local block = Props.block
local BASALT = Enum.Material.Basalt
local origin = CFrame.identity

local Theme = {}

Theme.playerSpawn = { 72, 8 }
Theme.style = {
	ground = rgb(108, 94, 92),
	groundMaterial = BASALT,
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

-- A strip along a smooth curve, flat on the ground. Points are { x, z, tangentX, tangentZ, width }.
local function ribbon(parent, a, b, layer, extra, color, texture)
	local y = 0.02 + layer * 0.012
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
	beam.Segments = 24
	beam.Width0, beam.Width1 = a[5] + extra, b[5] + extra
	beam.Color = ColorSequence.new(color)
	beam.LightInfluence = 0
	-- beams sort by distance, which is a tie here: from low angles the banks would cover the lava
	beam.ZOffset = layer * 0.01
	beam.LightEmission = 0
	beam.Brightness = if layer < 2 then 1 else 1.6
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
		ribbon(ctx.ground, a, b, 0, 3, rgb(62, 46, 42))
		ribbon(ctx.ground, a, b, 1, 1, rgb(120, 30, 12))
		ribbon(ctx.ground, a, b, 2, 0, LAVA)
		ribbon(ctx.ground, a, b, 3, -0.4, HOT, "rbxasset://textures/particles/smoke_main.dds")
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
-- One mesh stretched to different widths and heights reads as a mountain range.
local RIDGE = {
	-- x, z, yaw, scale, width, height
	{ -92, -84, 20, 0.9, 1.3, 1 },
	{ -44, -100, 110, 0.8, 1, 0.6 },
	{ 4, -92, 200, 0.7, 1.5, 0.7 },
	{ 52, -100, 300, 0.95, 1.2, 1.1 },
	{ 102, -86, 50, 0.9, 1.3, 0.8 },
	{ 140, -34, 160, 0.95, 1, 1.2 },
	{ 136, 20, 250, 0.9, 1.4, 0.65 },
	{ 112, 84, 90, 0.95, 1.2, 1.1 },
	{ 66, 102, 10, 0.8, 1.5, 0.6 },
	{ 14, 104, 170, 0.9, 1.4, 0.9 },
	{ -38, 102, 340, 0.75, 1.5, 0.55 },
	{ -96, 92, 60, 0.95, 1.2, 1.15 },
	{ -138, 38, 130, 0.9, 1, 0.7 },
	{ -142, -26, 220, 1, 1.1, 1.1 },
}
local function ridge(parent)
	for _, r in RIDGE do
		local hill = Props.mesh(parent, "Volcano", Props.at(r[1], r[2], r[3]), r[4], false)
		local body = hill and hill:FindFirstChild("Body")
		if body then
			body.Size *= Vector3.new(r[5], r[6], 1)
			body.Position = Vector3.new(r[1], body.Size.Y / 2 - 4, r[2])
		end
	end
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	ridge(parent)
	Props.skyline(parent, rgb(196, 70, 34), rgb(74, 22, 24), 330)

	-- the bones: the skull stares at the crossroads, the rib cage trails off to the right
	Props.meshes(parent, {
		{ "DragonSkull", 40, -40, 150, 2.5 },
		{ "DragonRibs", 74, -40, 20, 2.7 },
		{ "ForgeTower", -78, 10, 125, 1.4 },
		{ "Volcano", -34, -190, 180, 1.7, 0, false },
	})
	smokeAt(parent, -34, 84, -190, rgb(96, 74, 74), 20, 2)
	smokeAt(parent, -78, 30, 10, rgb(70, 58, 60), 3, 2)

	-- lava comes down from the volcano, runs under the road and past the crystal; the seam between the two
	-- strips lies under the road
	river(ctx, { { -66, -96, 4, 26, 8 }, { -56.5, -20, 0, 28, 5.5 }, { -40, 66, 14, 26, 13 } })
	river(ctx, { { 128, -20, -44, 22, 7 }, { 34, 72, -10, 40, 12 } })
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
