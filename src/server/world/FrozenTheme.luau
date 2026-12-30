local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball
local ICE = Enum.Material.Ice

local Theme = {}

Theme.playerSpawn = { 71, 24 }
Theme.style = {
	ground = rgb(232, 241, 250),
	groundMaterial = Enum.Material.Snow,
	path = rgb(112, 178, 226),
	pathMaterial = Enum.Material.SmoothPlastic,
	pathEdge = rgb(62, 104, 164),
	pathEdgeMaterial = Enum.Material.SmoothPlastic,
	padRim = rgb(122, 80, 56),
	padRimMaterial = Enum.Material.Wood,
	padTop = rgb(214, 158, 96),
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
	ship(parent, Props.at(-52, -82, 6), rgb(150, 82, 58), rgb(250, 242, 220))
	ship(parent, Props.at(2, -86, -8), rgb(60, 92, 150), rgb(255, 250, 240))
	ship(parent, Props.at(112, -8, 82), rgb(70, 120, 110), rgb(255, 226, 180))
	Scatter.landmark(ctx, 78, -52, 7, 27, function()
		lighthouse(parent, Props.at(78, -52))
	end)

	Scatter.landmark(ctx, -63, 4, 8, 7, function()
		igloo(parent, Props.at(-63, 4, 55))
	end)
	Scatter.landmark(ctx, -93, -20, 8, 7, function()
		igloo(parent, Props.at(-93, -20, 80))
	end)
	for _, spot in { { -47, -8, 25 }, { 66, -36, -30 } } do
		Scatter.landmark(ctx, spot[1], spot[2], 2, 7.5, function()
			snowman(parent, Props.at(spot[1], spot[2], spot[3]))
		end)
	end
	-- cargo waiting on the quay and in the open corners
	for _, c in
		{
			{ -18, -55, 3 },
			{ -14.5, -56, 2.4 },
			{ 36, -55, 3.2 },
			{ 40, -54, 2.2 },
			{ 72, 36, 3 },
			{ 68, 39, 2.4 },
			{ 84, 6, 3 },
			{ -46, 8, 3 },
			{ -42.5, 6, 2.2 },
			{ 64, -44, 2.6 },
			{ 6, 35, 3 },
			{ 10, 37, 2.2 },
		}
	do
		Scatter.landmark(ctx, c[1], c[2], c[3] * 0.6, c[3], function()
			Props.crate(parent, Props.at(c[1], c[2], c[1] * 7), c[3])
		end)
	end
	for _, b in
		{
			{ -10, -55 },
			{ 44, -56 },
			{ 84, 30 },
			{ 76, 40 },
			{ -44, 12 },
			{ 2, 38 },
			{ -55, -54 },
			{ 66, 31 },
		}
	do
		Scatter.landmark(ctx, b[1], b[2], 1.2, 2.6, function()
			Props.barrel(parent, Props.at(b[1], b[2]))
		end)
	end
	for _, lamp in { { -38, 9 }, { -38, -9 }, { 66, -10 }, { 30, 34 }, { -24, -54 }, { 30, -55 } } do
		Scatter.landmark(ctx, lamp[1], lamp[2], 1.2, 6, function()
			Props.lamp(parent, Props.at(lamp[1], lamp[2]), rgb(255, 214, 130))
		end)
	end
	Scatter.patches(ctx, rgb(221, 234, 249), Enum.Material.Snow, {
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
			{ 128, -60, 15 },
			{ 140, 45, 12 },
			{ 96, -96, 9 },
		}
	do
		iceberg(parent, Props.at(berg[1], berg[2], berg[1]), berg[3])
	end
	for _, h in { { -170, -90, 90 }, { -195, 10, 80 } } do
		ball(parent, flat, h[1], -h[3] * 0.2, h[2], h[3], SNOW, Enum.Material.Snow).CastShadow = false
	end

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
	pines({ -125, -82, -55, 65 }, 16)
	pines({ -74, 76, -47, 47 }, 6)
	pines({ 78, 90, -40, 60 }, 5)
	pines({ -100, 90, 52, 80 }, 10)

	Scatter.run(ctx, { -76, 88, -55, 70 }, {
		count = 34,
		radius = 1.4,
		gap = 2,
		make = function(x, z, rng)
			local s = rng:NextNumber(1.6, 3.2)
			ball(parent, flat, x, -s * 0.22, z, s, SNOW, Enum.Material.Snow)
		end,
	})
end

return Theme
