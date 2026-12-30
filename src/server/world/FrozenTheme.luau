-- Frostbreak Harbor: polar night. A wreck lies in the ice between the two gates, the lighthouse stands over the
-- crystal, norse houses line the shore under the northern lights.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local SNOW = Enum.Material.Snow

local Theme = {}

Theme.playerSpawn = { 71, 24 }
Theme.style = {
	ground = rgb(104, 122, 156),
	groundMaterial = SNOW,
	path = rgb(170, 176, 190),
	pathMaterial = Enum.Material.Cobblestone,
	pathEdge = rgb(58, 66, 88),
	pathEdgeMaterial = Enum.Material.Slate,
	padRim = rgb(54, 60, 80),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(206, 220, 240),
	slotApron = rgb(48, 58, 84),
	shoulder = rgb(74, 88, 118),
	shoulderMaterial = Enum.Material.Ground,
	worn = rgb(192, 198, 210),
	print = rgb(120, 130, 154),
	kerb = rgb(92, 104, 132),
	kerbAlt = rgb(72, 82, 108),
	kerbMaterial = Enum.Material.Slate,
	stone = rgb(96, 108, 134),
	gateStone = rgb(62, 72, 96),
	gateMaterial = Enum.Material.Cobblestone,
	gateTrim = rgb(34, 42, 62),
	gateGlow = rgb(70, 210, 255),
}

-- { key, x, z, yaw (0 faces the camera), scale }
Theme.props = {
	{ "Shipwreck", -87, 1, 104, 2.53 },
	{ "Lighthouse", 84, -22, 0, 1.35 },

	-- ice pressed up around the hull
	{ "IceSpikes", -66, -7, 20, 0.98 },
	{ "IceSpikes", -67, 9, 140, 0.78 },
	{ "SnowRocks", -58, 2, 60, 0.78 },
	{ "Barrels", -56, -7, 30, 1 },
	{ "IceSpikes", -106, -14, 80, 1.56 },
	{ "IceSpikes", -108, 14, 200, 1.43 },

	-- the shore street
	{ "HarborHouse", -64, -55, 16, 1.12 },
	{ "HarborHouse", -39, -58, -14, 1.18 },
	{ "HarborHouse", 22, -55, 10, 1.18 },
	{ "HarborHouse", 48, -57, -22, 1.12 },
	{ "WhaleBones", -7, -53, 12, 2.31 },
	{ "Barrels", 9, -45, 40, 1.25 },
	{ "Barrels", -52, -50, -20, 1 },
	{ "SnowRocks", 62, -46, 30, 1.3 },
	{ "SnowPine", 70, -48, 0, 1.65 },
	{ "SnowPine", 78, -44, 90, 1.35 },
	{ "SnowPine", -82, -50, 40, 1.65 },
	{ "SnowPine", -90, -44, 10, 1.42 },

	-- around the lighthouse and the crystal
	{ "SnowRocks", 74, -14, 100, 1.04 },
	{ "SnowRocks", 92, -12, 10, 1.43 },
	{ "Barrels", 72, -30, 0, 1.25 },
	{ "Banner", 79, 3, 20, 1.75 },
	{ "Banner", 79, 17, -10, 1.75 },

	-- the front: bones on the right, camp on the left
	{ "WhaleBones", 28, 36, -12, 2.1 },
	{ "IceSpikes", 8, 34, 60, 0.91 },
	{ "SnowRocks", 44, 34, 200, 0.91 },
	{ "HarborHouse", 80, 42, -36, 1.12 },
	{ "Barrels", 66, 37, 70, 1.25 },
	{ "SnowPine", -84, 46, 70, 1.65 },
	{ "SnowPine", -76, 52, 200, 1.8 },
	{ "SnowRocks", -62, 50, 20, 1.17 },
	{ "SnowPine", -20, 47, 20, 1.42 },
	{ "SnowPine", -13, 51, 120, 1.72 },
	{ "SnowRocks", -4, 46, 310, 1.04 },
	{ "SnowPine", 96, 30, 0, 1.65 },
}

Theme.backdrop = {
	{ "SnowRocks", -160, -120, 20, 13, -4 },
	{ "SnowRocks", -80, -170, 200, 16.9, -5 },
	{ "SnowRocks", 50, -175, 70, 18.2, -6 },
	{ "SnowRocks", 150, -120, 140, 13, -4 },
	{ "SnowRocks", -195, 0, 90, 11.7, -4 },
	{ "SnowRocks", 190, 0, 270, 11.7, -4 },
	{ "IceSpikes", -26, -84, 30, 2.34, -1 },
	{ "IceSpikes", 6, -92, 100, 3.12, -1 },
	{ "IceSpikes", 84, -80, 200, 2.21, -1 },
	{ "IceSpikes", -112, -70, 260, 2.6, -1 },
}

local LAMP = rgb(255, 206, 128)
local WINDOW = rgb(255, 160, 72)
local ICE = rgb(52, 96, 132)

-- Overlapping turned slabs give the ice a broken shoreline instead of a straight one.
local function seaIce(ctx)
	local function slab(x, z, width, depth, yaw, y, color)
		local size = Vector3.new(width, 0.1, depth)
		local part = Props.part(ctx.ground, size, Props.at(x, z, yaw, y - 0.05), color, Enum.Material.Glacier)
		part.CastShadow = false
	end
	for i, s in
		{
			{ -92, 0, 56, 26, 8 },
			{ -88, 2, 48, 32, -14 },
			{ -104, -2, 50, 40, 30 },
			{ -150, 0, 100, 60, 4 },
			{ 0, -112, 340, 80, 0 },
			{ -80, -78, 90, 26, 7 },
			{ 0, -76, 70, 26, -5 },
			{ 80, -78, 90, 30, -8 },
		}
	do
		slab(s[1], s[2], s[3], s[4], s[5], 0.012 + i * 0.002, ICE)
	end
	-- floes tilted up where the hull broke through
	for i, f in { { -72, 13, 9 }, { -80, 17, 7 }, { -98, 16, 11 }, { -70, 1, 6 }, { -100, -14, 10 } } do
		local lean = CFrame.Angles(math.rad(10 + i * 3), i * 1.3, math.rad(i * 5 - 12))
		local size = Vector3.new(f[3], 1, f[3] * 0.7)
		Props.part(
			ctx.parent,
			size,
			Props.at(f[1], f[2], 0, 0.1) * lean,
			rgb(150, 196, 220),
			Enum.Material.Glacier
		)
	end
end

local function lamp(ctx, x, z, height)
	local parent = ctx.parent
	local at = Props.at(x, z, 0, height)
	Dressing.light(parent, at, LAMP, 60, 3)
	Dressing.stain(ctx, x - 6, z + 8, 46, 40, LAMP, 0.62)
	-- the beam that sweeps over the harbor; the client turns it
	local head = Props.motion(parent, "spin", 0.35, 0)
	local hub = Dressing.hub(head, at)
	head.PrimaryPart = hub
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	to.Position = Vector3.new(0, -4, 90)
	from.Parent, to.Parent = hub, hub
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = from, to
	beam.Width0, beam.Width1 = 2, 22
	beam.FaceCamera = true
	beam.Segments = 1
	beam.CurveSize0, beam.CurveSize1 = 0, 0
	beam.Color = ColorSequence.new(LAMP)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(0.72, 1)
	beam.Parent = hub
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	seaIce(ctx)
	Dressing.props(ctx, Theme.props)
	Dressing.backdrop(ctx, Theme.backdrop)
	lamp(ctx, 84, -22, 26)

	for _, w in { { -61, -45 }, { -40, -47 }, { 22, -44 }, { 76, 50 } } do
		Dressing.stain(ctx, w[1], w[2], 24, 14, WINDOW, 0.45)
	end
	for _, w in { { -50, -46 }, { 34, -45 } } do
		Dressing.light(parent, Props.at(w[1], w[2], 0, 6), WINDOW, 34, 1.8)
	end
	for _, s in { { -36, -60 }, { 25, -57 } } do
		Dressing.smoke(parent, Props.at(s[1], s[2], 0, 14), 2.4, rgb(120, 130, 160), 1.2)
	end
	Dressing.light(parent, Props.at(-74, 0, 0, 7), rgb(70, 220, 255), 40, 2)
	for _, b in { { 77, -3, 1 }, { 63, 29, 1 } } do
		local bowl = Dressing.brazier(ctx, b[1], b[2], b[3])
		if bowl then
			Dressing.fire(parent, bowl, 2.4, 9)
			Dressing.light(parent, bowl + Vector3.new(0, 2, 0), rgb(255, 150, 60), 24, 1.8)
		end
	end

	local green, teal, violet = rgb(60, 255, 150), rgb(50, 200, 255), rgb(140, 80, 255)
	Dressing.aurora(parent, -2, {
		{ -90, -96, 90, 70, 12, green, teal },
		{ -30, -104, 100, 84, -8, teal, violet },
		{ 30, -98, 90, 74, 10, green, violet },
		{ 90, -106, 100, 80, -14, teal, green },
	})
	for _, g in { { -20, -78, 120, 44 }, { 60, -84, 110, 40 }, { -92, 2, 60, 44 } } do
		Dressing.stain(ctx, g[1], g[2], g[3], g[4], rgb(60, 230, 190), 0.6)
	end

	-- wind packed snow and bare frozen earth
	local pale, deep = rgb(150, 170, 204), rgb(58, 72, 104)
	for i, s in
		{
			{ -44, 0, 30, 36, pale },
			{ -10, -14, 24, 40, deep },
			{ -6, 22, 44, 26, pale },
			{ 34, 8, 26, 34, deep },
			{ 0, -50, 70, 20, pale },
			{ 34, 36, 70, 30, pale },
			{ 72, -30, 40, 40, deep },
			{ -50, 50, 90, 26, deep },
			{ 80, 34, 50, 50, deep },
			{ -40, -50, 60, 18, deep },
			{ 0, 74, 200, 40, deep },
		}
	do
		Dressing.stain(ctx, s[1], s[2], s[3], s[4], s[5], 0.2, i * 47 % 30 - 15)
	end

	local function wood(area, count)
		Scatter.run(ctx, area, {
			count = count,
			radius = 3,
			height = 14,
			gap = 0.5,
			make = function(x, z, rng)
				local at = { "SnowPine", x, z, rng:NextInteger(0, 359), rng:NextNumber(1.3, 2) }
				Dressing.backdrop(ctx, { at })
			end,
		})
	end
	wood({ 100, 135, -60, 60 }, 14)
	wood({ -135, -96, 30, 64 }, 8)
	wood({ -135, -96, -64, -28 }, 7)

	Scatter.run(ctx, { -76, 76, -44, 46 }, {
		count = 14,
		radius = 1.5,
		height = 1.5,
		gap = 5,
		make = function(x, z, rng)
			local key = if rng:NextNumber() < 0.35 then "IceSpikes" else "SnowRocks"
			Dressing.backdrop(ctx, { { key, x, z, rng:NextInteger(0, 359), rng:NextNumber(0.28, 0.45) } })
		end,
	})

	Props.weather(parent, 42, Enum.NormalId.Bottom, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(226, 238, 255)),
		Size = NumberSequence.new(0.6),
		Transparency = NumberSequence.new(0.15),
		Lifetime = NumberRange.new(7, 8),
		Rate = 22,
		Speed = NumberRange.new(5, 7),
		SpreadAngle = Vector2.new(14, 14),
		Acceleration = Vector3.new(0.6, 0, 0.2),
		LightInfluence = 0.2,
	})
end

return Theme
