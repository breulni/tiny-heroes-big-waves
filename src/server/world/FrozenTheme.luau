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
	hillRock = "SnowRocks",
	ground = rgb(150, 162, 184),
	groundMaterial = SNOW,
	path = rgb(206, 194, 182),
	pathMaterial = Enum.Material.Cobblestone,
	pathEdge = rgb(88, 92, 108),
	pathEdgeMaterial = Enum.Material.Slate,
	padRim = rgb(54, 60, 80),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(176, 190, 212),
	slotApron = rgb(74, 82, 104),
	shoulder = rgb(96, 104, 126),
	shoulderMaterial = Enum.Material.Ground,
	worn = rgb(216, 204, 192),
	print = rgb(166, 158, 154),
	kerb = rgb(128, 134, 150),
	kerbAlt = rgb(104, 110, 128),
	kerbMaterial = Enum.Material.Slate,
	stone = rgb(96, 108, 134),
	gateStone = rgb(62, 72, 96),
	gateMaterial = Enum.Material.Cobblestone,
	gateTrim = rgb(34, 42, 62),
	gateGlow = rgb(60, 170, 230),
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
	{ "IceSpikes", -11, -52, 12, 1.3 },
	{ "IceSpikes", -2, -57, 80, 1.7 },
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

	-- the front: Bones on the right, woods on the left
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
	{ "IceSpikes", -26, -84, 30, 2.34, -1 },
	{ "IceSpikes", 6, -92, 100, 3.12, -1 },
	{ "IceSpikes", 84, -80, 200, 2.21, -1 },
	{ "IceSpikes", -112, -70, 260, 2.6, -1 },
}

local LAMP = rgb(255, 206, 128)
local WINDOW = rgb(255, 160, 72)
-- above 1 on purpose: a decal this bright looks lit
local POOL = rgb(520, 270, 110)
local GLOW = rgb(70, 420, 360)
local ICE = rgb(104, 142, 172)

-- Overlapping turned slabs give the ice a broken shoreline instead of a straight one.
local function seaIce(ctx)
	local function slab(x, z, width, depth, yaw, y, color)
		local size = Vector3.new(width, 0.1, depth)
		local part = Props.part(ctx.ground, size, Props.at(x, z, yaw, y - 0.05), color, Enum.Material.Glacier)
		part.CastShadow = false
	end
	for i, s in
		{
			{ -88, 1, 52, 22, 6 },
			{ -84, 1, 30, 30, 38 },
			{ -97, 3, 34, 34, 62 },
			{ -110, -3, 36, 36, 25 },
			{ -124, 4, 40, 44, 50 },
			{ 0, -112, 340, 80, 0 },
			{ -80, -78, 90, 26, 7 },
			{ 0, -76, 70, 26, -5 },
			{ 80, -78, 90, 30, -8 },
		}
	do
		slab(s[1], s[2], s[3], s[4], s[5], 0.012 + i * 0.002, ICE)
	end
	-- floes tilted up where the hull broke through
	for i, f in
		{
			{ -72, 14, 8 },
			{ -82, 19, 7 },
			{ -99, 19, 11 },
			{ -68, 1, 6 },
			{ -101, -16, 10 },
			{ -86, -15, 6 },
			{ -74, -13, 7 },
		}
	do
		local lean = CFrame.Angles(math.rad(10 + i * 3), i * 1.3, math.rad(i * 5 - 12))
		local size = Vector3.new(f[3], 1, f[3] * 0.7)
		Props.part(
			ctx.parent,
			size,
			Props.at(f[1], f[2], 0, 0.1) * lean,
			rgb(186, 208, 224),
			Enum.Material.Glacier
		)
	end
end

-- The ribs of a whale that was dragged ashore, open to the sky.
local function whale(ctx, x, z, yaw)
	local base = Props.at(x, z, yaw)
	local bone = rgb(238, 230, 208)
	local function rib(from, to, thick)
		local size = Vector3.new(thick, thick, (to - from).Magnitude + thick * 0.4)
		local cf = base * CFrame.lookAt((from + to) / 2, to)
		Props.part(ctx.parent, size, cf, bone, Enum.Material.Limestone)
	end
	for i = 0, 6 do
		local reach = math.sin((i + 1.6) / 8.4 * math.pi)
		local along = (i - 3) * 2.7
		for _, side in { -1, 1 } do
			local foot = Vector3.new(along, -0.4, side * 2 * reach)
			local elbow = Vector3.new(along + 0.3, 3.8 * reach, side * 4.6 * reach)
			rib(foot, elbow, 0.95)
			rib(elbow, Vector3.new(along + 1.1, 8 * reach, side * 2.7 * reach), 0.65)
		end
		rib(Vector3.new(along - 1.1, 0.2, 0), Vector3.new(along + 1.1, 0.2, 0), 1.3)
	end
	-- the skull
	for _, side in { -1, 1 } do
		rib(Vector3.new(-10.5, 1.2, side * 1.6), Vector3.new(-17, 0.5, side * 0.5), 1.4)
	end
	rib(Vector3.new(-9.4, 1, 0), Vector3.new(-12.5, 1.4, 0), 3.2)
end

local function lamp(ctx, x, z, height)
	local parent = ctx.parent
	local at = Props.at(x, z, 0, height)
	Dressing.light(parent, at, LAMP, 32, 2)
	Dressing.stain(ctx, x - 6, z + 8, 40, 34, POOL, 0.72)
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
	-- fades to both sides of the beam
	beam.Texture = "rbxasset://textures/gradient.png"
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(0.5, 1)
	beam.Parent = hub
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	seaIce(ctx)
	Dressing.props(ctx, Theme.props)
	Dressing.backdrop(ctx, Theme.backdrop)
	Dressing.ridges(ctx, { rgb(58, 76, 108), rgb(86, 112, 150), rgb(196, 212, 236) })
	whale(ctx, 30, 37, -8)
	lamp(ctx, 84, -22, 26)

	for _, w in { { -61, -45 }, { -40, -47 }, { 22, -44 }, { 76, 50 } } do
		Dressing.stain(ctx, w[1], w[2], 20, 12, POOL, 0.72)
	end
	for _, w in { { -50, -46 }, { 34, -45 } } do
		Dressing.light(parent, Props.at(w[1], w[2], 0, 6), WINDOW, 13, 1.4)
	end
	for _, s in { { -36, -60 }, { 25, -57 } } do
		Dressing.smoke(parent, Props.at(s[1], s[2], 0, 14), 2.4, rgb(120, 130, 160), 1.2)
	end
	Dressing.light(parent, Props.at(-74, 0, 0, 7), rgb(70, 220, 255), 20, 1)
	for _, b in { { 77, -3, 1 }, { 63, 29, 1 } } do
		local bowl = Dressing.brazier(ctx, b[1], b[2], b[3])
		if bowl then
			Dressing.fire(parent, bowl, 2.4, 9)
			Dressing.light(parent, bowl + Vector3.new(0, 2, 0), rgb(255, 150, 60), 13, 1.3)
		end
	end

	local green, teal, violet = rgb(60, 255, 150), rgb(50, 200, 255), rgb(140, 80, 255)
	for _, ribbon in
		{
			{ -40, -160, 56, 280, 70, 8, 24, green, teal },
			{ 70, -180, 84, 260, 80, -12, -20, teal, violet },
			{ -90, 150, 80, 240, 70, 172, 22, green, violet },
		}
	do
		Dressing.aurora(parent, ribbon)
	end
	for _, g in { { -20, -78, 120, 44 }, { 60, -84, 110, 40 }, { -92, 2, 60, 44 } } do
		Dressing.stain(ctx, g[1], g[2], g[3], g[4], GLOW, 0.72)
	end

	-- wind packed snow and bare frozen earth
	local pale, deep = rgb(330, 360, 420), rgb(66, 84, 122)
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
		Dressing.stain(
			ctx,
			s[1],
			s[2],
			s[3],
			s[4],
			s[5],
			if s[5] == pale then 0.5 else 0.25,
			i * 47 % 30 - 15
		)
	end

	local function wood(area, count)
		Scatter.run(ctx, area, {
			count = count,
			radius = 3,
			height = 14,
			gap = 0.5,
			make = function(x, z, rng)
				local at = { "SnowPine", x, z, rng:NextInteger(0, 359), rng:NextNumber(1.8, 2.9) }
				Dressing.backdrop(ctx, { at })
			end,
		})
	end
	wood({ 104, 132, -66, 80 }, 22)
	wood({ -132, -100, 28, 80 }, 12)
	wood({ -132, -104, -66, -28 }, 9)
	wood({ -112, 112, 82, 106 }, 32)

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
