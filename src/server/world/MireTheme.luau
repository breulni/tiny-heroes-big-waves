-- Blackwater Mire: the war road crosses a drowned temple town. Black water everywhere, banks of mud between it, a
-- witch who still keeps her lights on, and serpents of stone that watch the road.
local Props = require(script.Parent.Props)
local Stage = require(script.Parent.MireStage)

local rgb = Color3.fromRGB
local origin = CFrame.identity
local MUD = Enum.Material.Mud

local Theme = {}

Theme.playerSpawn = { 70, 24 }
Theme.style = {
	ground = rgb(158, 134, 104),
	groundMaterial = MUD,
	shoulder = rgb(66, 54, 44),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(92, 88, 82),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(236, 214, 176),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(146, 142, 130),
	kerbAlt = rgb(104, 102, 96),
	kerbMaterial = Enum.Material.Slate,
	padRim = rgb(166, 172, 150),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(206, 210, 188),
	stone = rgb(108, 118, 104),
	gateStone = rgb(52, 60, 52),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(110, 255, 120),
	overgrowth = rgb(98, 104, 66),
}

local WATER = rgb(8, 24, 32)
local SKY = rgb(96, 158, 168)
local STEP = rgb(112, 124, 104)
local WITCH = rgb(120, 255, 90)
local TEAL = rgb(60, 230, 200)
local LANTERN = rgb(255, 150, 58)

local DAMP = rgb(150, 176, 140)

-- see Stage:props
local KINDS = {
	Mushrooms = { radius = 2.2, height = 6 },
	Rowboat = { radius = 3.4, height = 3.5, tint = rgb(140, 130, 136), other = { "Cart", 0.9, DAMP } },
	SerpentIdol = { radius = 3, height = 13, other = { "Statue", 0.93, DAMP } },
	SunkenTemple = {
		radius = 17,
		height = 24,
		tint = rgb(120, 128, 140),
		other = { "CastleRuin", 1.05, DAMP },
	},
	SwampRocks = { radius = 3.4, height = 5, tint = rgb(130, 128, 134), other = { "Rubble", 1.4, DAMP } },
	SwampTree = { radius = 3.6, height = 17, other = { "DeadTree", 1.5, rgb(140, 150, 130) } },
	Totem = { radius = 1.4, height = 9, tint = rgb(120, 110, 126), other = { "Pillar", 0.8, DAMP } },
	WitchHut = { radius = 5, height = 15, tint = rgb(112, 104, 128), other = { "House1", 0.95, DAMP } },
}

local function water(parent, part)
	part.Reflectance = 0.2
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- { x, z, width, depth, yaw }
local HEADLANDS = {
	{ -80, -40, 56 },
	{ -36, -44, 58, 28, -9 },
	{ 6, -56, 66 },
	{ 48, -44, 52, 30, 13 },
	{ 82, -36, 46, 44, 38 },
	{ 86, 12, 58 },
	{ -78, 40, 44, 42, 31 },
	{ -34, 45, 60, 32, -8 },
	{ 10, 40, 48, 34, 14 },
}

-- One wide sheet of water with the mud banks on top of it: a slab under the roads, and headlands of every shape
-- that hide its straight sides. A headland without a depth is round.
function Theme.buildGround(model)
	local lake = Props.solid(Props.block(model, origin, 0, -2.12, -60, 760, 4, 620, WATER))
	lake.Name = "Lake"
	water(model, lake)
	local color = Theme.style.ground
	local bank = Props.solid(Props.block(model, origin, 0, -1, -2, 164, 2, 84, color, MUD))
	bank.Name = "Ground"
	for i, h in HEADLANDS do
		-- never level with a neighbour, that flickers
		local y = -1.004 - i % 4 * 0.004
		local x, z, width, depth, yaw = h[1], h[2], h[3], h[4], h[5]
		Props.solid(
			if depth
				then Props.block(
					model,
					CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0),
					0,
					0,
					0,
					width,
					2,
					depth,
					color,
					MUD
				)
				else Props.drum(model, origin, x, y, z, width, 2, color, MUD)
		)
	end
end

-- { x, z, diameter }
local POOLS = {
	-- around the witch
	{ -84, 0, 42 },
	{ -68, 10, 26 },
	-- inside the bends of the road
	{ -32, -19, 20 },
	{ 5, -7, 22 },
	{ -14, 19, 21 },
	{ 31, -7, 15 },
	{ 55, -29, 17 },
	-- the flooded market in front
	{ 62, 42, 34 },
	{ 82, 38, 28 },
	{ 42, 45, 25 },
	{ 90, -22, 24 },
}

Theme.props = {
	{ "SunkenTemple", 4, -78, 0, 1.3, -1 },
	{ "SerpentIdol", -26, -58, 14, 1.15 },
	{ "SerpentIdol", 34, -60, -16, 1.15 },

	{ "WitchHut", -83, 3, 28, 1.6 },
	{ "Totem", -71, -14, 20, 1.3 },
	{ "Totem", -76, 27, -10, 1.3 },
	{ "Rowboat", -72, 7, 60, 1.1, -0.4 },
	{ "Mushrooms", -88, -21, 0, 1.2 },
	{ "SwampTree", -92, 22, 40, 1.2 },

	{ "Mushrooms", -32, -20, 60, 0.9 },
	{ "SwampRocks", 5, -8, 30, 0.9, -0.6 },
	{ "Mushrooms", -15, 19, 200, 0.95 },
	{ "Mushrooms", 30, -8, 130, 0.7 },
	{ "Totem", 48, -57, 0, 1.3 },

	{ "Rowboat", 60, 42, -50, 1.35, -0.4 },
	{ "SerpentIdol", 88, 28, -30, 0.95 },
	{ "Mushrooms", 48, 44, 0, 1.1 },
	{ "SwampRocks", 74, 46, 80, 1.2, -0.5 },
	{ "Mushrooms", 90, -22, 300, 1.2 },

	{ "SwampTree", -92, -54, 0, 1.4 },
	{ "SwampTree", -54, -62, 120, 1.3 },
	{ "SwampTree", 62, -64, 200, 1.4 },
	{ "SwampTree", 102, -30, 80, 1.3 },
	{ "SwampTree", 100, 44, 150, 1.4 },
	{ "SwampTree", -84, 60, 260, 1.3 },
	{ "SwampTree", 20, 60, 20, 1.1 },
}

function Theme.decorate(ctx)
	local parent = ctx.parent
	local stage = Stage.new(ctx, Vector3.new(190, 1, 116), 3)
	Props.skyline(parent, rgb(142, 170, 92), rgb(24, 62, 56), 110, 470)

	for _, p in POOLS do
		local pool = Props.drum(ctx.ground, origin, p[1], -0.01, p[2], p[3], 0.1, WATER)
		water(ctx.ground, pool)
		-- wet black earth around the water
		stage:stain(p[1], p[2], p[3] * 1.75, p[3] * 1.6, p[1] * 7, rgb(20, 24, 16), 0)
	end
	for _, p in POOLS do
		-- the evening sky in the water
		stage:stain(p[1] - p[3] * 0.1, p[2] - p[3] * 0.14, p[3] * 0.62, p[3] * 0.26, -8, SKY, 0.35)
	end
	-- and the moon, a path of light over the lake
	stage:stain(24, -128, 130, 34, 88, rgb(150, 230, 180), 0.35, 1.2)
	stage:stain(24, -118, 90, 12, 88, rgb(220, 255, 220), 0.4, 1.2)
	-- broad steps rise out of the water to the temple door
	for i = 0, 1 do
		local size = 34 - i * 6
		local step = Props.block(
			parent,
			origin,
			4,
			0.2 + i * 0.7,
			-62 - i * 3,
			size,
			1.2,
			8,
			STEP,
			Enum.Material.Slate
		)
		step.CastShadow = false
	end
	stage:props(KINDS, Theme.props)

	-- the banks sink into the lake without a hard line
	for _, s in
		{
			{ -76, 60, 66, 20, -16 },
			{ -14, 58, 90, 20, 6 },
			{ 44, 56, 70, 18, 0 },
			{ -78, -62, 64, 18, 14 },
			{ -38, -52, 40, 16, 0 },
			{ 66, -62, 68, 18, -12 },
			{ -96, -20, 70, 18, 86 },
			{ 101, 6, 90, 20, 100 },
		}
	do
		stage:stain(s[1], s[2], s[3], s[4], s[5], rgb(10, 22, 20), 0)
	end

	-- shallows: mud just below the water, so that the shore frays
	for _, s in
		{
			{ -102, -44, 34, 26, 40 },
			{ -58, -62, 44, 16, -14 },
			{ -26, -63, 30, 18, 20 },
			{ 28, -62, 40, 20, -24 },
			{ 72, -62, 36, 22, 30 },
			{ 108, -28, 34, 24, 70 },
			{ 114, 24, 40, 20, 100 },
			{ -102, 48, 36, 24, -36 },
			{ -60, 64, 40, 18, 12 },
			{ -8, 62, 46, 18, -10 },
			{ 30, 58, 34, 22, 26 },
		}
	do
		stage:stain(s[1], s[2], s[3], s[4], s[5], rgb(96, 80, 60), 0)
	end

	-- moss on the high banks, peat along the roads
	local moss, peat = rgb(112, 136, 58), rgb(30, 26, 18)
	for _, s in
		{
			{ -66, -34, 46, 26, 0, moss },
			{ -36, 8, 50, 22, 10, moss },
			{ -36, 30, 30, 40, 80, moss },
			{ 4, -48, 70, 24, 0, moss },
			{ 26, 28, 44, 26, -8, moss },
			{ 54, 12, 60, 20, 4, moss },
			{ 74, -30, 44, 40, 20, moss },
			{ -76, 46, 50, 26, 12, moss },
			{ 12, -26, 30, 22, 40, peat },
			{ -58, -14, 26, 50, 90, peat },
			{ 34, -36, 40, 26, 0, peat },
			{ -14, 44, 60, 20, 5, peat },
			{ 80, 14, 40, 24, 0, peat },
			{ 0, 14, 40, 26, 30, peat },
		}
	do
		stage:stain(s[1], s[2], s[3], s[4], s[5], s[6], 0)
	end

	-- light: the witch, the temple door, and mushrooms that glow in the dark corners
	stage:light(-80, 9, 10, WITCH, 24, 1.2)
	stage:stain(-78, 14, 46, 34, 0, WITCH, 0.82, 1)
	stage:light(4, 9, -58, WITCH, 20, 0.6)
	stage:stain(4, -56, 46, 18, 0, WITCH, 0.82, 1)
	for _, m in { { -32, -17 }, { -15, 21 }, { 30, -2 }, { 48, 46 }, { 90, -20 }, { -88, -18 } } do
		stage:stain(m[1], m[2], 20, 16, 0, TEAL, 0.74, 1.1)
	end
	-- lanterns of the garrison: warm islands along the road
	for _, l in { { -62, -26 }, { 2, -24 }, { 40, 11 }, { -38, 26 }, { 66, -10 }, { 72, 12 } } do
		stage:stain(l[1], l[2], 34, 26, l[1], LANTERN, 0.8, 1)
	end
	stage:light(2, 7, -24, LANTERN, 24, 0.6)
	stage:light(66, 7, -4, LANTERN, 24, 0.6)
	stage:light(-44, 7, 26, LANTERN, 24, 0.6)
	stage:light(48, 5, 44, TEAL, 16, 1.2)
	stage:light(-15, 5, 19, TEAL, 14, 1.2)

	-- mist lies on the water, never thick enough to hide a monster
	local mist = rgb(150, 184, 190)
	for _, v in
		{
			{ -88, 2.2, -4, 70, 40, 80, 0.86 },
			{ 66, 2.4, 50, 90, 36, 6, 0.88 },
			{ 0, 3, -66, 150, 30, 0, 0.88 },
			{ -20, 3, 72, 190, 40, -4, 0.84 },
			{ 112, 3, -10, 110, 40, 92, 0.84 },
			{ 0, 5, -112, 320, 60, 3, 0.78 },
		}
	do
		stage:veil(v[1], v[2], v[3], v[4], v[5], v[6], mist, v[7], 0.02)
	end

	-- the dead forest: black trunks close by, pale ones deeper in the fog
	local rng = Random.new(5)
	for ring, look in
		{
			{ 26, 1.0, 15, 26, rgb(18, 28, 24) },
			{ 30, 1.35, 22, 36, rgb(36, 58, 48) },
			{ 30, 1.8, 30, 46, rgb(44, 74, 60) },
		}
	do
		for i = 1, look[1] do
			local angle = (i + rng:NextNumber(-0.4, 0.4)) / look[1] * math.pi * 2
			local away = look[2] * rng:NextNumber(0.94, 1.12)
			local x, z = math.cos(angle) * 128 * away, math.sin(angle) * 96 * away - 6
			-- the front stays low: the play camera looks over it
			local height = rng:NextNumber(look[3], look[4]) * (if z > 40 and ring == 1 then 0.6 else 1)
			stage:deadTree(x, z, height, look[5], rng)
		end
	end

	-- fireflies
	stage:emitter(nil, {
		Texture = Stage.SPARK,
		Color = ColorSequence.new(rgb(214, 255, 120), rgb(90, 255, 140)),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 0.75),
			NumberSequenceKeypoint.new(0.55, 0.25),
			NumberSequenceKeypoint.new(0.8, 0.75),
			NumberSequenceKeypoint.new(1, 0),
		}),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(4, 7),
		Rate = 16,
		Speed = NumberRange.new(0.6, 1.8),
		SpreadAngle = Vector2.new(80, 80),
		EmissionDirection = Enum.NormalId.Top,
	})
	stage:emitter(stage:point(-84, 24, 0), {
		Texture = Stage.SMOKE,
		Color = ColorSequence.new(rgb(110, 170, 96)),
		Size = NumberSequence.new(2, 7),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(5, 7),
		Rate = 1.4,
		Speed = NumberRange.new(3, 4),
		Acceleration = Vector3.new(1, 0, -0.4),
		Rotation = NumberRange.new(0, 360),
	})
end

return Theme
