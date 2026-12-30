local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball

local Theme = {}

Theme.playerSpawn = { 72, 24 }
Theme.style = {
	ground = rgb(112, 190, 78),
	groundMaterial = Enum.Material.Grass,
	path = rgb(238, 200, 132),
	pathMaterial = Enum.Material.Sand,
	pathEdge = rgb(160, 112, 70),
	pathEdgeMaterial = Enum.Material.Ground,
	padRim = rgb(120, 126, 140),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(240, 236, 220),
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
	ball(parent, hub, 0, 0, 0.4, 1.6, rgb(90, 62, 44))
	for i = 0, 3 do
		local arm = hub * CFrame.Angles(0, 0, math.rad(90 * i))
		block(parent, arm, 0, 4.6, 0.3, 0.5, 9.2, 0.4, rgb(120, 82, 52), Enum.Material.Wood)
		block(parent, arm, 1.3, 5.6, 0.2, 2.2, 6.6, 0.15, rgb(255, 250, 235), Enum.Material.Fabric)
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
	ball(parent, cf, 2.5, 0.7, -3.5, 1.8, rgb(255, 214, 60))
	ball(parent, cf, 3.2, 1.6, -3.5, 1.1, rgb(255, 214, 60))
	block(parent, cf, 3.9, 1.5, -3.5, 0.6, 0.25, 0.5, rgb(255, 140, 40))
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
	local function cottage(x, z, yaw, roofIndex)
		Scatter.landmark(ctx, x, z, 6.5, 10, function()
			Props.cottage(parent, Props.at(x, z, yaw), WALL, ROOFS[roofIndex])
		end)
	end

	-- village row behind the arena
	cottage(-62, -60, 8, 1)
	cottage(-34, -59, -6, 2)
	cottage(-6, -62, 4, 3)
	cottage(22, -59, -8, 4)
	cottage(50, -61, 6, 1)
	cottage(88, -28, -70, 3)
	cottage(-91, 6, 72, 2)
	-- in the open corners of the arena
	cottage(68, -36, -30, 2)
	cottage(68, 40, -150, 4)

	Scatter.landmark(ctx, 84, -54, 8, 22, function()
		windmill(parent, Props.at(84, -54, -25))
	end)
	Scatter.landmark(ctx, -56, 24, 11, 2, function()
		pond(parent, Props.at(-56, 24))
	end)
	Scatter.landmark(ctx, -67, 6, 3.5, 6, function()
		well(parent, Props.at(-67, 6, 20))
	end)
	for _, spot in { { -38, 38, 20 }, { -33, 42, -40 }, { 70, -12, 70 } } do
		Scatter.landmark(ctx, spot[1], spot[2], 2, 2.6, function()
			hay(parent, Props.at(spot[1], spot[2], spot[3]))
		end)
	end

	local fence = rgb(250, 244, 230)
	for _, f in
		{
			{ -48, -52, 0, 14 },
			{ 8, -52, 0, 14 },
			{ -56, 40, 0, 14 },
			{ -81, 30, 90, 14 },
			{ 10, 51, 0, 21 },
		}
	do
		Props.fence(parent, Props.at(f[1], f[2], f[3]), f[4], fence)
		layout:reserve(f[1], f[2], 2)
	end
	for _, lamp in { { -46, 8 }, { 62, -20 }, { 40, 40 } } do
		Scatter.landmark(ctx, lamp[1], lamp[2], 1.2, 6, function()
			Props.lamp(parent, Props.at(lamp[1], lamp[2]), rgb(255, 226, 140))
		end)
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

	Scatter.patches(ctx, rgb(121, 196, 80), Enum.Material.Grass, {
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

	-- flower beds in the front of the arena, where anything taller would block the view
	for _, bed in { { -20, 41 }, { 4, 39 }, { 24, 41 }, { -67, 42 } } do
		Scatter.landmark(ctx, bed[1], bed[2], 4.5, 0.8, function()
			drum(
				parent,
				CFrame.identity,
				bed[1],
				0.08,
				bed[2],
				8,
				0.2,
				rgb(150, 104, 68),
				Enum.Material.Ground
			)
			for i = 0, 3 do
				local angle = math.rad(i * 90 + 20)
				ball(
					parent,
					CFrame.identity,
					bed[1] + math.cos(angle) * 2.6,
					0.5,
					bed[2] + math.sin(angle) * 2.6,
					1.3,
					PETALS[i % 5 + 1]
				)
			end
			ball(parent, CFrame.identity, bed[1], 0.7, bed[2], 1.9, PETALS[2])
		end)
	end

	Scatter.run(ctx, { -76, 76, -47, 47 }, {
		count = 18,
		radius = 0.9,
		gap = 3,
		make = function(x, z, rng)
			Props.flower(parent, Props.at(x, z, rng:NextInteger(0, 359)), PETALS[rng:NextInteger(1, #PETALS)])
		end,
	})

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
	trees({ -76, 76, -48, 48 }, 9)
	trees({ -112, -82, -70, 62 }, 11)
	trees({ 82, 112, -70, 62 }, 11)
	trees({ -100, 100, -84, -68 }, 11)

	Scatter.run(ctx, { -90, 90, 49, 70 }, {
		count = 14,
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
	Scatter.run(ctx, { -100, 100, -75, 75 }, {
		count = 20,
		radius = 1,
		gap = 4,
		make = function(x, z, rng)
			Props.flower(parent, Props.at(x, z, rng:NextInteger(0, 359)), PETALS[rng:NextInteger(1, #PETALS)])
		end,
	})
end

return Theme
