local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball

local Theme = {}

Theme.playerSpawn = { 72, 24 }
Theme.style = {
	ground = rgb(106, 182, 70),
	groundMaterial = Enum.Material.Grass,
	path = rgb(238, 200, 132),
	pathMaterial = Enum.Material.Sand,
	pathEdge = rgb(176, 124, 76),
	pathEdgeMaterial = Enum.Material.Ground,
	padRim = rgb(120, 126, 140),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(255, 248, 226),
	slotApron = rgb(76, 136, 60),
	shoulder = rgb(94, 156, 64),
	shoulderMaterial = Enum.Material.Grass,
	worn = rgb(226, 182, 114),
	print = rgb(188, 140, 86),
	kerb = rgb(218, 212, 200),
	kerbAlt = rgb(182, 174, 168),
	kerbMaterial = Enum.Material.Slate,
	stone = rgb(150, 150, 165),
	gateStone = rgb(108, 96, 120),
	gateMaterial = Enum.Material.Cobblestone,
	gateTrim = rgb(88, 58, 112),
	gateGlow = rgb(190, 90, 255),
}

local WALL = rgb(250, 232, 200)
local ROOFS = { rgb(224, 74, 66), rgb(66, 128, 220), rgb(244, 156, 50), rgb(150, 92, 196) }
local LEAVES = { rgb(64, 158, 66), rgb(92, 176, 58), rgb(46, 136, 84), rgb(242, 140, 170) }
local PETALS =
	{ rgb(255, 92, 110), rgb(255, 204, 50), rgb(176, 120, 255), rgb(255, 255, 255), rgb(255, 140, 200) }

local function windmill(parent, cf)
	drum(parent, cf, 0, 3, 0, 9, 6, rgb(240, 226, 196), Enum.Material.Brick)
	drum(parent, cf, 0, 9, 0, 7.4, 6, rgb(248, 236, 208), Enum.Material.Brick)
	drum(parent, cf, 0, 12.8, 0, 8.4, 1.6, rgb(198, 70, 60))
	ball(parent, cf, 0, 13.6, 0, 6, rgb(198, 70, 60))
	block(parent, cf, 0, 1.8, 4.45, 2.4, 3.6, 0.4, rgb(120, 76, 48), Enum.Material.WoodPlanks)
	local hub = cf * CFrame.new(0, 11, 4.6) * CFrame.Angles(0, 0, math.rad(20))
	local sails = Props.motion(parent, "spin", 0.55, 0, Vector3.zAxis)
	sails.PrimaryPart = ball(sails, hub, 0, 0, 0.4, 1.6, rgb(90, 62, 44))
	for i = 0, 3 do
		local arm = hub * CFrame.Angles(0, 0, math.rad(90 * i))
		block(sails, arm, 0, 4.6, 0.3, 0.5, 9.2, 0.4, rgb(120, 82, 52), Enum.Material.Wood)
		block(sails, arm, 1.3, 5.6, 0.2, 2.2, 6.6, 0.15, rgb(255, 250, 235), Enum.Material.Fabric)
	end
end

local function pond(parent, cf)
	drum(parent, cf, 0, 0.04, 0, 19, 0.1, rgb(214, 190, 140), Enum.Material.Sand)
	drum(parent, cf, 0, 0.09, 0, 16.5, 0.1, rgb(70, 178, 232), Enum.Material.Glass)
	for _, pad in { { -3, 2, 2.6 }, { 4, -1, 2 }, { 1, 4.5, 1.6 } } do
		drum(parent, cf, pad[1], 0.19, pad[2], pad[3], 0.1, rgb(60, 150, 70))
	end
	ball(parent, cf, -3, 0.6, 2, 0.9, rgb(255, 150, 190))
	-- a duck
	local duck = Props.motion(parent, "bob", 1.8, 0.15)
	duck.PrimaryPart = ball(duck, cf, 2.5, 0.7, -3.5, 1.8, rgb(255, 214, 60))
	ball(duck, cf, 3.2, 1.6, -3.5, 1.1, rgb(255, 214, 60))
	block(duck, cf, 3.9, 1.5, -3.5, 0.6, 0.25, 0.5, rgb(255, 140, 40))
	for i = 0, 6 do
		local a = math.rad(i * 51 + 8)
		Props.rock(
			parent,
			cf * CFrame.new(math.cos(a) * 9, -0.2, math.sin(a) * 9) * CFrame.Angles(0, a * 3, 0),
			rgb(150, 152, 160),
			0.7
		)
	end
end

local function well(parent, cf)
	drum(parent, cf, 0, 1.1, 0, 4.4, 2.2, rgb(146, 140, 150), Enum.Material.Cobblestone)
	drum(parent, cf, 0, 2.25, 0, 3.2, 0.15, rgb(60, 150, 210), Enum.Material.Glass)
	for _, x in { -1.8, 1.8 } do
		block(parent, cf, x, 3, 0, 0.4, 3.6, 0.4, rgb(120, 82, 52), Enum.Material.Wood)
	end
	Props.roof(parent, cf, 4.6, 5, 1.6, 4, rgb(224, 74, 66))
end

-- soil with raised rows of round crops
local function field(parent, cf, width, depth, crop, size)
	block(parent, cf, 0, 0.1, 0, width, 0.2, depth, rgb(146, 98, 62), Enum.Material.Ground).CastShadow = false
	local rows = math.floor(depth / 3)
	for row = 1, rows do
		local z = -depth / 2 + (row - 0.5) * depth / rows
		local ridge =
			block(parent, cf, 0, 0.3, z, width - 1.2, 0.3, 1.3, rgb(118, 78, 50), Enum.Material.Ground)
		ridge.CastShadow = false
		for x = -width / 2 + 1.8, width / 2 - 1.5, 2.6 do
			ball(parent, cf, x, 0.65 + size * 0.3, z, size * 1.3, crop).CastShadow = false
		end
	end
end

local function sunflower(parent, cf)
	drum(parent, cf, 0, 1.4, 0, 0.3, 2.8, rgb(62, 130, 50))
	ball(parent, cf, 0.5, 1.2, 0, 0.9, rgb(78, 156, 58))
	local head = cf * CFrame.new(0, 3, 0.1) * CFrame.Angles(math.rad(-40), 0, 0)
	Props.part(
		parent,
		Vector3.new(0.35, 2.2, 2.2),
		head * CFrame.Angles(0, math.rad(90), 0),
		rgb(255, 208, 40),
		nil,
		Enum.PartType.Cylinder
	)
	ball(parent, head, 0, 0, 0.15, 0.95, rgb(120, 76, 40))
end

local function mushrooms(parent, cf, cap)
	for _, m in { { 0, 0, 1 }, { 1.3, 0.6, 0.65 }, { -0.9, 0.9, 0.5 } } do
		local s = m[3]
		drum(parent, cf, m[1], 0.7 * s, m[2], 0.7 * s, 1.4 * s, rgb(248, 240, 220))
		ball(parent, cf, m[1], 1.5 * s, m[2], 1.8 * s, cap)
	end
end

local function marketCart(parent, cf)
	block(parent, cf, 0, 1.4, 0, 5, 1, 3, rgb(160, 104, 62), Enum.Material.WoodPlanks)
	for _, x in { -2.2, 2.2 } do
		Props.part(
			parent,
			Vector3.new(0.5, 2, 2),
			cf * CFrame.new(x, 1, 1.6) * CFrame.Angles(0, math.rad(90), 0),
			rgb(92, 62, 44),
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
		block(parent, cf, x, 3, -1.2, 0.3, 2.4, 0.3, rgb(120, 82, 52))
	end
	Props.roof(parent, cf * CFrame.new(0, 0, -0.6), 4.2, 5.6, 1.2, 3.2, rgb(232, 72, 86))
	for i, x in { -1.6, -0.4, 0.8, 1.8 } do
		ball(parent, cf, x, 2.3, 0.2, 1.1, PETALS[i])
	end
end

local function hay(parent, cf)
	Props.part(
		parent,
		Vector3.new(3, 2.6, 2.6),
		cf * CFrame.new(0, 1.3, 0),
		rgb(236, 200, 84),
		Enum.Material.Fabric,
		Enum.PartType.Cylinder
	)
end

function Theme.decorate(ctx)
	local parent, layout = ctx.parent, ctx.layout
	local function cottage(x, z, yaw, roofIndex, smoking)
		Scatter.landmark(ctx, x, z, 6.5, 10, function(atX, atZ)
			Props.cottage(parent, Props.at(atX, atZ, yaw), WALL, ROOFS[roofIndex], smoking)
		end)
	end

	-- village row behind the arena
	cottage(-62, -60, 8, 1)
	cottage(-34, -59, -6, 2, true)
	cottage(-6, -62, 4, 3)
	cottage(22, -59, -8, 4, true)
	cottage(50, -61, 6, 1)
	cottage(88, -28, -70, 3)
	cottage(-91, 6, 72, 2)
	-- in the open corners of the arena
	cottage(68, -36, -30, 2, true)
	cottage(68, 40, -150, 4)

	Scatter.landmark(ctx, 84, -54, 8, 22, function(x, z)
		windmill(parent, Props.at(x, z, -25))
	end)
	Scatter.landmark(ctx, -56, 24, 11, 2, function(x, z)
		pond(parent, Props.at(x, z))
	end)
	Scatter.landmark(ctx, -67, 6, 3.5, 6, function(x, z)
		well(parent, Props.at(x, z, 20))
	end)
	for _, spot in { { -38, 38, 20 }, { -33, 42, -40 }, { 70, -12, 70 } } do
		Scatter.landmark(ctx, spot[1], spot[2], 2, 2.6, function(x, z)
			hay(parent, Props.at(x, z, spot[3]))
		end)
	end

	local fence = rgb(250, 244, 230)
	for _, f in
		{
			{ -48, -52, 0, 14 },
			{ 8, -52, 0, 14 },
			{ -62, 50, 0, 14 },
			{ -81, 30, 90, 14 },
			{ 10, 51, 0, 21 },
		}
	do
		Props.fence(parent, Props.at(f[1], f[2], f[3]), f[4], fence)
		layout:reserve(f[1], f[2], 2)
	end
	for _, lamp in { { -46, 8 }, { 62, -20 }, { 40, 40 } } do
		Scatter.landmark(ctx, lamp[1], lamp[2], 1.2, 6, function(x, z)
			Props.lamp(parent, Props.at(x, z), rgb(255, 226, 140))
		end)
	end

	-- farm plots and little scenes fill the open ground
	local function scene(x, z, radius, height, make, yaw)
		Scatter.landmark(ctx, x, z, radius, height, function(px, pz)
			make(Props.at(px, pz, yaw or 0))
		end)
	end
	local cabbage, carrot, berry = rgb(140, 214, 90), rgb(255, 146, 48), rgb(232, 70, 96)
	for _, f in
		{
			{ -61, -43, 9, 15, 9, cabbage, 1.3, 4 },
			{ 57, -42, 7, 11, 9, carrot, 0.9, -6 },
			{ -12, -43, 7.5, 13, 8, berry, 1, 0 },
			{ -48, 37, 6.5, 10, 8, carrot, 0.9, 8 },
		}
	do
		scene(f[1], f[2], f[3], 1.6, function(cf)
			field(parent, cf, f[4], f[5], f[6], f[7])
		end, f[8])
	end
	scene(20, -43, 4, 5, function(cf)
		marketCart(parent, cf)
	end, 12)
	for _, s in { { -45, -42 }, { -42, -45 }, { -38.5, -42.5 }, { 70, 26 }, { 73, 23 }, { -70, -40 } } do
		scene(s[1], s[2], 1.4, 3.4, function(cf)
			sunflower(parent, cf)
		end)
	end
	for _, m in { { -68, -10 }, { 72, -20 }, { -22, -42 }, { 62, 46 }, { -72, 38 } } do
		scene(m[1], m[2], 2, 2.6, function(cf)
			mushrooms(parent, cf, if m[1] % 4 == 0 then rgb(232, 70, 80) else rgb(255, 156, 60))
		end, m[1] * 3)
	end
	-- little groves: a tree with a bush and a rock at its foot
	for i, g in { { -75, -10 }, { -68, -52 }, { 74, -2 }, { 72, 6 }, { 34, -43 }, { -46, -4 }, { -72, 22 } } do
		scene(g[1], g[2], 3.6, 8, function(cf)
			Props.tree(parent, cf, LEAVES[i % 3 + 1], 1.15)
			Props.bush(parent, cf * CFrame.new(1.8, 0, 1.4), LEAVES[(i + 1) % 3 + 1], 0.8)
			Props.rock(parent, cf * CFrame.new(-2, 0, 1.2), rgb(166, 168, 178), 0.8)
		end, i * 67)
	end

	-- raised meadows at the back corners and sides
	for i, t in
		{
			{ -114, -62, 34, 4 },
			{ -122, -28, 28, 2.4 },
			{ 114, -58, 32, 4.5 },
			{ 124, -20, 28, 2.4 },
			{ -122, 36, 30, 2 },
			{ 122, 34, 32, 2.2 },
			{ -56, -94, 36, 5 },
			{ 40, -94, 36, 4 },
		}
	do
		Scatter.terrace(
			ctx,
			t[1],
			t[2],
			t[3],
			t[4],
			rgb(128, 198, 80),
			rgb(150, 112, 80),
			Enum.Material.Grass,
			function(y)
				for j = 0, 2 do
					local a = math.rad(i * 50 + j * 125)
					local x, z = t[1] + math.cos(a) * t[3] * 0.26, t[2] + math.sin(a) * t[3] * 0.26
					local spot = Props.at(x, z, j * 90, y)
					if j == 2 then
						Props.bush(parent, spot, LEAVES[i % 3 + 1], 1.4)
					else
						Props.tree(parent, spot, LEAVES[(i + j) % 3 + 1], 1.3 + j * 0.3)
					end
				end
			end
		)
	end

	-- soft hills close the horizon
	for _, h in
		{
			{ -150, -150, 90 },
			{ -60, -190, 120 },
			{ 50, -175, 100 },
			{ 140, -140, 95 },
			{ -190, -40, 80 },
			{ 190, -30, 80 },
		}
	do
		ball(parent, CFrame.identity, h[1], -h[3] * 0.22, h[2], h[3], rgb(128, 196, 92), Enum.Material.Grass).CastShadow =
			false
	end

	Scatter.patches(ctx, rgb(118, 192, 74), Enum.Material.Grass, {
		{ -62, 26, 34 },
		{ -30, 40, 20 },
		{ 14, 38, 26 },
		{ 66, 34, 24 },
		{ 70, -38, 26 },
		{ -10, -40, 22 },
		{ -70, -44, 18 },
		{ 40, -40, 16 },
		{ -96, -20, 28 },
		{ 100, 24, 32 },
		{ -40, -70, 30 },
		{ 44, 66, 30 },
		{ -52, 66, 24 },
	})

	Scatter.patches(ctx, rgb(99, 174, 69), Enum.Material.Grass, {
		{ -68, 14, 16 },
		{ -44, -38, 18 },
		{ 24, 38, 15 },
		{ 70, -8, 18 },
		{ -24, -44, 14 },
		{ 54, 42, 20 },
		{ -90, 44, 24 },
		{ 92, -44, 26 },
		{ -13, 30, 9 },
	})
	Scatter.patches(ctx, rgb(134, 186, 76), Enum.Material.Grass, {
		{ -52, 20, 11 },
		{ 66, -28, 13 },
		{ 2, -38, 10 },
		{ 30, 44, 12 },
	})

	-- flower beds in the front of the arena, where anything taller would block the view
	for _, bed in { { -20, 41 }, { 4, 39 }, { 24, 41 }, { -67, 42 } } do
		Scatter.landmark(ctx, bed[1], bed[2], 4.5, 0.8, function(x, z)
			drum(parent, CFrame.identity, x, 0.08, z, 8, 0.2, rgb(150, 104, 68), Enum.Material.Ground)
			for i = 0, 3 do
				local angle = math.rad(i * 90 + 20)
				ball(
					parent,
					CFrame.identity,
					x + math.cos(angle) * 2.6,
					0.5,
					z + math.sin(angle) * 2.6,
					1.3,
					PETALS[i % 5 + 1]
				)
			end
			ball(parent, CFrame.identity, x, 0.7, z, 1.9, PETALS[2])
		end)
	end

	local function trees(area, count)
		Scatter.run(ctx, area, {
			count = count,
			radius = 3,
			height = 9,
			gap = 0.6,
			make = function(x, z, rng)
				local leaf = LEAVES[if rng:NextNumber() < 0.15 then 4 else rng:NextInteger(1, 3)]
				Props.tree(parent, Props.at(x, z, rng:NextInteger(0, 359)), leaf, rng:NextNumber(1.1, 1.5))
			end,
		})
	end
	trees({ -76, 76, -48, 48 }, 8)
	trees({ -112, -82, -60, 56 }, 11)
	trees({ 82, 112, -60, 56 }, 11)
	trees({ -96, 96, -76, -66 }, 8)

	-- boulders frame the front corners
	for _, area in { { -96, -62, 46, 62 }, { 62, 96, 46, 62 } } do
		Scatter.run(ctx, area, {
			count = 4,
			radius = 2.4,
			gap = 1,
			make = function(x, z, rng)
				local size = rng:NextNumber(1.4, 2.2)
				Props.rock(parent, Props.at(x, z, rng:NextInteger(0, 359)), rgb(164, 168, 180), size)
				Props.bush(parent, Props.at(x + 2.4, z + 1), LEAVES[rng:NextInteger(1, 3)], 1.2)
			end,
		})
	end
	Scatter.tufts(ctx, { -76, 76, -47, 47 }, 24, rgb(66, 140, 48))
	Scatter.tufts(ctx, { -96, 96, -66, 62 }, 10, rgb(172, 226, 90))

	Scatter.run(ctx, { -90, 90, 49, 70 }, {
		count = 8,
		radius = 2,
		gap = 3,
		make = function(x, z, rng)
			Props.bush(
				parent,
				Props.at(x, z, rng:NextInteger(0, 359)),
				LEAVES[rng:NextInteger(1, 3)],
				rng:NextNumber(0.8, 1.3)
			)
		end,
	})
	Scatter.run(ctx, { -92, 92, -52, 56 }, {
		count = 26,
		radius = 0.9,
		gap = 3,
		make = function(x, z, rng)
			Props.flower(parent, Props.at(x, z, rng:NextInteger(0, 359)), PETALS[rng:NextInteger(1, #PETALS)])
		end,
	})
end

return Theme
