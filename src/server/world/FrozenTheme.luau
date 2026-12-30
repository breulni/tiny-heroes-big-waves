local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball
local ICE = Enum.Material.Ice

local Theme = {}

Theme.playerSpawn = { 71, 24 }
Theme.style = {
	ground = rgb(184, 208, 238),
	groundMaterial = Enum.Material.Snow,
	path = rgb(98, 170, 228),
	worn = rgb(132, 196, 240),
	print = rgb(74, 136, 200),
	shoulder = rgb(156, 184, 226),
	shoulderMaterial = Enum.Material.Snow,
	kerb = rgb(250, 252, 255),
	kerbAlt = rgb(150, 178, 220),
	kerbMaterial = Enum.Material.Snow,
	slotApron = rgb(112, 146, 196),
	pathMaterial = Enum.Material.SmoothPlastic,
	pathEdge = rgb(62, 104, 164),
	pathEdgeMaterial = Enum.Material.SmoothPlastic,
	padRim = rgb(122, 80, 56),
	padRimMaterial = Enum.Material.Wood,
	padTop = rgb(232, 170, 98),
	padTopMaterial = Enum.Material.WoodPlanks,
	stone = rgb(120, 140, 176),
	gateStone = rgb(150, 204, 240),
	gateMaterial = Enum.Material.Ice,
	gateTrim = rgb(44, 70, 128),
	gateGlow = rgb(80, 240, 220),
}

local SEA = rgb(92, 170, 222)
local SNOW = rgb(250, 252, 255)
local PINE = rgb(42, 112, 104)
local WOOD = rgb(150, 100, 66)

-- a harbor house with a snowy roof
local function house(parent, cf, wall, trim)
	block(parent, cf, 0, 3, 0, 8, 6, 6.4, wall, Enum.Material.WoodPlanks)
	Props.roof(parent, cf, 6, 9.4, 3.4, 8.2, trim)
	Props.roof(parent, cf, 6.7, 9.6, 3.2, 7.2, SNOW, Enum.Material.Snow)
	block(parent, cf, 0, 1.6, 3.25, 1.9, 3.2, 0.3, trim)
	for _, x in { -2.7, 2.7 } do
		block(parent, cf, x, 3.2, 3.25, 1.7, 1.8, 0.3, rgb(255, 214, 120), Enum.Material.Neon).CastShadow =
			false
		block(parent, cf, x, 4.3, 3.35, 2.1, 0.35, 0.5, SNOW).CastShadow = false
	end
	local chimney = block(parent, cf, 2.4, 8.6, -1.2, 1.2, 2.8, 1.2, rgb(120, 96, 110), Enum.Material.Brick)
	Props.smoke(chimney, rgb(236, 240, 250), 1.1, 0.8)
end

local function penguin(parent, cf, scarf)
	local dark = rgb(38, 46, 78)
	ball(parent, cf, 0, 1.1, 0, 2, dark)
	ball(parent, cf, 0, 1, 0.45, 1.5, SNOW)
	ball(parent, cf, 0, 2.5, 0, 1.4, dark)
	block(parent, cf, 0, 2.4, 0.8, 0.45, 0.3, 0.6, rgb(255, 160, 40))
	drum(parent, cf, 0, 1.95, 0, 1.6, 0.35, scarf)
end

-- uneven snow ledge that hides the straight edge of a quay
local function drift(parent, x, z, width, height)
	local flat = CFrame.identity
	local base = drum(parent, flat, x, height / 2, z, width, height, SNOW, Enum.Material.Snow)
	base.CastShadow = false
	local top = drum(parent, flat, x - width * 0.12, height + 0.2, z, width * 0.62, 0.5, rgb(232, 242, 255))
	top.CastShadow = false
end

local function crystals(parent, cf, size)
	for i, shard in { { 0, 5, 0 }, { 1.4, 3.2, -22 }, { -1.3, 2.8, 26 } } do
		local height = shard[2] * size
		local piece = Props.part(
			parent,
			Vector3.new(1.2 * size, height, 1.2 * size),
			cf
				* CFrame.new(shard[1] * size, height * 0.42, 0)
				* CFrame.Angles(0, math.rad(45 * i), math.rad(shard[3])),
			if i == 2 then rgb(196, 236, 255) else rgb(120, 204, 250),
			ICE
		)
		piece.Transparency = 0.15
		piece.CastShadow = false
	end
end

local function sled(parent, cf)
	for _, x in { -1.1, 1.1 } do
		block(parent, cf, x, 0.25, 0, 0.3, 0.3, 5, rgb(90, 60, 46), Enum.Material.Wood)
	end
	block(parent, cf, 0, 0.75, -0.3, 2.8, 0.35, 3.8, rgb(232, 72, 86), Enum.Material.WoodPlanks)
	block(parent, cf, 0, 1.5, -0.6, 1.8, 1.2, 1.8, rgb(236, 190, 90), Enum.Material.Fabric)
end

local function ship(parent, cf, hull, sail)
	block(parent, cf, 0, 1.8, 0, 14, 3.4, 6, hull, Enum.Material.WoodPlanks)
	block(parent, cf, 0, 3.7, 0, 14.4, 0.5, 6.4, rgb(232, 196, 130), Enum.Material.Wood)
	for _, side in { -1, 1 } do
		local wedge = Instance.new("WedgePart")
		wedge.Size = Vector3.new(6, 3.4, 4)
		wedge.CFrame = cf
			* CFrame.new(side * 9, 1.8, 0)
			* CFrame.Angles(0, math.rad(-90 * side), 0)
			* CFrame.Angles(0, 0, math.rad(180))
		wedge.Color = hull
		wedge.Material = Enum.Material.WoodPlanks
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanTouch = false
		wedge.CanQuery = false
		wedge.Parent = parent
	end
	block(parent, cf, -5, 5.2, 0, 4, 2.6, 4.6, hull:Lerp(rgb(255, 255, 255), 0.25))
	block(parent, cf, -5, 6.7, 0, 4.6, 0.5, 5.2, SNOW)
	drum(parent, cf, 1.5, 10, 0, 0.6, 13, WOOD, Enum.Material.Wood)
	block(parent, cf, 1.5, 11, 0.45, 7.5, 7, 0.25, sail, Enum.Material.Fabric)
	block(parent, cf, 1.5, 11, 0.6, 7.5, 1.6, 0.1, hull:Lerp(rgb(255, 80, 80), 0.5))
	block(parent, cf, 2.9, 16, 0, 2.4, 1.3, 0.15, rgb(230, 70, 80), Enum.Material.Fabric)
end

local function lighthouse(parent, cf)
	drum(parent, cf, 0, 1.2, 0, 13, 2.4, rgb(130, 138, 160), Enum.Material.Slate)
	local red, white = rgb(224, 66, 70), rgb(250, 248, 244)
	for i = 0, 4 do
		drum(parent, cf, 0, 4.4 + i * 4, 0, 8.4 - i * 0.8, 4, if i % 2 == 0 then red else white)
	end
	drum(parent, cf, 0, 22.8, 0, 7, 0.8, rgb(60, 66, 90))
	drum(parent, cf, 0, 24.6, 0, 3.6, 2.8, rgb(255, 232, 130), Enum.Material.Neon)
	drum(parent, cf, 0, 26.4, 0, 5, 0.9, red)
	ball(parent, cf, 0, 27.4, 0, 2.6, red)
end

local function dock(parent, cf, length)
	block(parent, cf, 0, 0.6, 0, 8, 0.5, length, rgb(168, 116, 76), Enum.Material.WoodPlanks)
	for i = 0, 3 do
		local z = -length / 2 + 1 + i * (length - 2) / 3
		for _, x in { -4.2, 4.2 } do
			drum(parent, cf, x, 1, z, 1.1, 2.6, rgb(110, 74, 52), Enum.Material.Wood)
			drum(parent, cf, x, 2.4, z, 1.3, 0.3, SNOW)
		end
	end
end

local function snowman(parent, cf)
	ball(parent, cf, 0, 1.5, 0, 3.4, SNOW)
	ball(parent, cf, 0, 3.8, 0, 2.5, SNOW)
	ball(parent, cf, 0, 5.6, 0, 1.8, SNOW)
	block(parent, cf, 0, 5.6, 1.2, 0.3, 0.3, 1.1, rgb(255, 140, 40))
	drum(parent, cf, 0, 4.85, 0, 2.2, 0.4, rgb(220, 60, 70), Enum.Material.Fabric)
	drum(parent, cf, 0, 6.9, 0, 1.3, 1.1, rgb(44, 48, 70))
	for _, x in { -0.4, 0.4 } do
		ball(parent, cf, x, 5.95, 0.75, 0.3, rgb(30, 30, 40))
	end
end

local function igloo(parent, cf)
	ball(parent, cf, 0, 0, 0, 12, rgb(224, 238, 252), ICE)
	ball(parent, cf, 0, 5.6, 0, 3, SNOW)
	Props.part(
		parent,
		Vector3.new(4, 5.4, 5.4),
		cf * CFrame.new(0, 0, 6) * CFrame.Angles(0, math.rad(90), 0),
		rgb(206, 226, 248),
		ICE,
		Enum.PartType.Cylinder
	)
	drum(
		parent,
		cf * CFrame.new(0, 1, 8.1) * CFrame.Angles(math.rad(90), 0, 0),
		0,
		0,
		0,
		3.4,
		0.2,
		rgb(40, 56, 96)
	)
end

local function iceberg(parent, cf, size)
	for i, piece in { { 0, 0, 1 }, { 0.55, 40, 0.65 }, { -0.5, 110, 0.5 } } do
		local s = size * piece[3]
		Props.part(
			parent,
			Vector3.new(s, s * 1.3, s),
			cf
				* CFrame.new(piece[1] * size, s * 0.2, i)
				* CFrame.Angles(math.rad(12 * i), math.rad(piece[2]), math.rad(24)),
			if i == 2 then SNOW else rgb(176, 220, 248),
			ICE
		)
	end
end

function Theme.decorate(ctx)
	local parent, layout = ctx.parent, ctx.layout
	local flat = CFrame.identity
	-- frozen sea behind and to the right of the harbor, with a quay edge
	block(parent, flat, 0, -0.04, -176, 598, 0.18, 228, SEA, ICE).CastShadow = false
	block(parent, flat, 196, -0.04, 54, 206, 0.18, 232, SEA, ICE).CastShadow = false
	block(parent, flat, -6, 0.2, -61, 198, 0.9, 2.4, rgb(130, 138, 160), Enum.Material.Cobblestone)
	block(parent, flat, 93, 0.2, 14, 2.4, 0.9, 150, rgb(130, 138, 160), Enum.Material.Cobblestone)

	dock(parent, Props.at(-32, -73), 24)
	dock(parent, Props.at(20, -73), 24)
	dock(parent, Props.at(105, 20, 90), 22)
	local function moored(cf, hull, sail, speed)
		local boat = Props.motion(parent, "bob", speed, 0.25)
		ship(boat, cf, hull, sail)
		local keel = block(boat, cf, 0, 0.3, 0, 1, 0.4, 1, hull)
		keel.Transparency = 1
		boat.PrimaryPart = keel
	end
	moored(Props.at(-52, -80, 6), rgb(176, 84, 58), rgb(255, 214, 90), 1.1)
	moored(Props.at(2, -83, -8), rgb(56, 92, 168), rgb(255, 250, 240), 0.9)
	moored(Props.at(108, -8, 82), rgb(60, 132, 112), rgb(255, 150, 140), 1)

	-- the straight quay disappears under snow ledges and rocks
	local rng = Random.new(5)
	for x = -96, 84, 22 do
		if math.abs(x + 32) > 8 and math.abs(x - 20) > 8 then
			drift(
				parent,
				x + rng:NextNumber(-3, 3),
				-61 + rng:NextNumber(-1, 1.5),
				rng:NextNumber(7, 11),
				1.1
			)
		end
	end
	for _, z in { -44, -16, 50 } do
		drift(parent, 93 + rng:NextNumber(-1, 1), z + rng:NextNumber(-3, 3), rng:NextNumber(7, 10), 1.1)
	end
	for _, r in { { -76, -64 }, { 44, -63 }, { 96, -40 } } do
		Props.rock(parent, Props.at(r[1], r[2], r[1] * 3), rgb(112, 130, 164), 2)
	end
	-- floes drift on the water, some with a penguin on board
	local scarves = { rgb(232, 72, 86), rgb(255, 190, 50), rgb(110, 200, 90) }
	for i, f in
		{
			{ -88, -76, 9 },
			{ -14, -78, 7 },
			{ 44, -76, 10 },
			{ 108, -46, 9 },
			{ 112, 46, 8 },
		}
	do
		local floe = Props.motion(parent, "bob", 0.8 + i % 3 * 0.25, 0.18)
		floe.PrimaryPart =
			drum(floe, flat, f[1], 0.35, f[2], f[3], 0.7, rgb(240, 248, 255), Enum.Material.Snow)
		drum(
			floe,
			flat,
			f[1] + f[3] * 0.3,
			0.3,
			f[2] + f[3] * 0.25,
			f[3] * 0.55,
			0.6,
			rgb(196, 228, 252),
			ICE
		)
		if i % 2 == 1 then
			penguin(floe, Props.at(f[1] - 1, f[2], i * 25 - 60, 0.7), scarves[i % 3 + 1])
		end
	end
	-- foam and light streaks break up the flat water
	for _, s in { { -70, -90, 16 }, { 36, -88, 14 }, { 84, -76, 18 } } do
		block(parent, flat, s[1], 0.07, s[2], s[3], 0.06, 0.8, rgb(206, 236, 255)).CastShadow = false
		block(parent, flat, s[1] + 5, 0.07, s[2] + 3, s[3] * 0.5, 0.06, 0.6, rgb(206, 236, 255)).CastShadow =
			false
	end
	Scatter.landmark(ctx, 78, -52, 7, 27, function(x, z)
		lighthouse(parent, Props.at(x, z))
	end)

	local function pines(area, count)
		Scatter.run(ctx, area, {
			count = count,
			radius = 2.5,
			height = 8,
			gap = 0.5,
			make = function(x, z, rng)
				Props.pine(parent, Props.at(x, z), PINE, SNOW, rng:NextNumber(0.85, 1.2))
			end,
		})
	end
	pines({ -112, -82, -44, 56 }, 9)
	pines({ -72, 76, -46, 46 }, 6)
	pines({ 80, 90, -40, 50 }, 3)

	-- colourful houses behind and beside the playfield
	local red, yellow, teal = rgb(214, 76, 72), rgb(248, 184, 60), rgb(56, 158, 156)
	for _, h in
		{
			{ -91, -44, 62, red, rgb(96, 50, 70) },
			{ -92, 8, 85, teal, rgb(40, 74, 108) },
			{ -90, 36, 112, yellow, rgb(150, 76, 60) },
			{ -68, -50, 20, yellow, rgb(150, 76, 60) },
			{ 8, -51, -4, red, rgb(96, 50, 70) },
		}
	do
		Scatter.landmark(ctx, h[1], h[2], 6, 10, function(x, z)
			house(parent, Props.at(x, z, h[3]), h[4], h[5])
		end)
	end

	Scatter.landmark(ctx, -63, 4, 8, 7, function(x, z)
		igloo(parent, Props.at(x, z, 55))
	end)
	Scatter.landmark(ctx, -93, -20, 8, 7, function(x, z)
		igloo(parent, Props.at(x, z, 80))
	end)
	for _, spot in { { 66, -36, -30 } } do
		Scatter.landmark(ctx, spot[1], spot[2], 2, 7.5, function(x, z)
			snowman(parent, Props.at(x, z, spot[3]))
		end)
	end
	-- cargo waiting on the quay and in the open corners
	for _, c in
		{
			{ -18, -55, 3 },
			{ -14.5, -56, 2.4 },
			{ 72, 36, 3 },
			{ 6, 35, 3 },
		}
	do
		Scatter.landmark(ctx, c[1], c[2], c[3] * 0.6, c[3], function(x, z)
			Props.crate(parent, Props.at(x, z, c[1] * 7), c[3])
		end)
	end
	for _, b in
		{
			{ -10, -55 },
			{ 76, 40 },
			{ -44, 12 },
		}
	do
		Scatter.landmark(ctx, b[1], b[2], 1.2, 2.6, function(x, z)
			Props.barrel(parent, Props.at(x, z))
		end)
	end
	for _, lamp in { { -38, 9 }, { 66, -10 }, { 30, 34 }, { -24, -54 } } do
		Scatter.landmark(ctx, lamp[1], lamp[2], 1.2, 6, function(x, z)
			Props.lamp(parent, Props.at(x, z), rgb(255, 214, 130))
		end)
	end
	local function scene(x, z, radius, height, make, yaw)
		Scatter.landmark(ctx, x, z, radius, height, function(px, pz)
			make(Props.at(px, pz, yaw or 0))
		end)
	end
	for _, p in { { -46, -52, 30 }, { 71, -6, -70 }, { -38, 39, 60 } } do
		scene(p[1], p[2], 1.4, 3.2, function(cf)
			penguin(parent, cf, scarves[p[1] % 3 + 1])
		end, p[3])
	end
	for i, c in { { -68, 18 }, { -4, -43 }, { 62, -15 }, { -14, 40 }, { -69, -20 } } do
		scene(c[1], c[2], 2.4, 5, function(cf)
			crystals(parent, cf, 0.8 + i % 3 * 0.15)
		end, i * 50)
	end
	for _, s in { { 57, -42, -20 }, { -34, 40, -75 } } do
		scene(s[1], s[2], 3, 2.2, function(cf)
			sled(parent, cf)
		end, s[3])
	end
	Scatter.patches(ctx, rgb(160, 190, 232), Enum.Material.Snow, {
		{ -66, -6, 16 },
		{ -40, -46, 18 },
		{ 36, 40, 17 },
		{ 66, -20, 18 },
		{ 2, -34, 12 },
		{ -10, 40, 14 },
		{ 72, 12, 12 },
		{ -92, 20, 24 },
		{ -8, -14, 8 },
	})
	Scatter.patches(ctx, rgb(214, 232, 252), Enum.Material.Snow, {
		{ -64, 12, 30 },
		{ -30, 46, 22 },
		{ 14, 36, 28 },
		{ 70, -34, 26 },
		{ -12, -44, 24 },
		{ 74, 40, 20 },
		{ -68, -46, 18 },
		{ -96, 30, 30 },
		{ -110, -40, 26 },
		{ 40, 66, 34 },
		{ -48, 68, 24 },
	})

	-- skating patches
	for _, patch in { { -53, 9, 13 }, { 36, 36, 16 }, { -22, 40, 9 }, { 65, -27, 10 }, { -68, -13, 9 } } do
		if layout:isFree(patch[1], patch[2], patch[3] / 2) then
			drum(parent, flat, patch[1], 0.02, patch[2], patch[3], 0.08, rgb(174, 218, 250), ICE).CastShadow =
				false
		end
	end
	for _, berg in
		{
			{ -105, -105, 13 },
			{ -20, -122, 17 },
			{ 55, -102, 11 },
			{ 140, 45, 12 },
		}
	do
		iceberg(parent, Props.at(berg[1], berg[2], berg[1]), berg[3])
	end
	for _, h in { { -170, -90, 90 }, { -195, 10, 80 } } do
		ball(parent, flat, h[1], -h[3] * 0.2, h[2], h[3], SNOW, Enum.Material.Snow).CastShadow = false
	end
	for i, t in { { -118, -42, 32, 4 }, { -124, 2, 30, 2.6 }, { -116, 48, 34, 3 } } do
		Scatter.terrace(ctx, t[1], t[2], t[3], t[4], SNOW, rgb(112, 134, 176), Enum.Material.Snow, function(y)
			for j = -1, 1 do
				local cf = Props.at(t[1] + j * 8, t[2] + j * j * 5 - 4 + i, 0, y)
				Props.pine(parent, cf, PINE, SNOW, 1.2 + j * j * 0.3)
			end
		end)
	end

	Scatter.tufts(ctx, { -76, 76, -47, 47 }, 12, rgb(246, 251, 255))
	Scatter.tufts(ctx, { -96, 90, -52, 66 }, 8, rgb(120, 166, 180))
	Props.weather(parent, 42, Enum.NormalId.Bottom, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 255, 255)),
		Size = NumberSequence.new(0.7),
		Transparency = NumberSequence.new(0.15),
		Lifetime = NumberRange.new(7, 8),
		Rate = 14,
		Speed = NumberRange.new(5, 7),
		SpreadAngle = Vector2.new(14, 14),
		LightInfluence = 0.3,
	})

	pines({ -96, 90, 50, 68 }, 4)

	Scatter.run(ctx, { -76, 88, -55, 70 }, {
		count = 10,
		radius = 1.4,
		gap = 2,
		make = function(x, z, rng)
			local s = rng:NextNumber(1.6, 3.2)
			ball(parent, flat, x, -s * 0.22, z, s, SNOW, Enum.Material.Snow)
		end,
	})
end

return Theme
