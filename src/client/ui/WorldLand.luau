-- The painted land behind the world map. It changes along the road: night hills, ice, fire, a violet storm, swamp,
-- desert and at last the edge of the world.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Kit)
local Scene = require(script.Parent.Scene)
local WorldRoad = require(script.Parent.WorldRoad)
local WorldScenery = require(script.Parent.WorldScenery)

local WorldLand = {}

local rgb = Color3.fromRGB
local FOOT, SPILL, BLEED = WorldScenery.FOOT, WorldScenery.SPILL, WorldScenery.BLEED
local HORIZON = FOOT - 0.06
local peak, shine = WorldScenery.peak, WorldScenery.shine
local SKY, FAR, NEAR = 0.62, 0.7, 0.85 -- speed of the layers behind the ground

export type Land = { width: number, places: { Vector2 }, road: WorldRoad.Road }
local FRONT = 30 -- above the swells of the ground

type Range = { number }
type Ridge = { light: Color3, dark: Color3, base: Color3, high: Range, wide: Range, step: number }
type Biome = {
	sky: Color3,
	ground: Color3,
	haze: Color3,
	far: Ridge,
	near: Ridge,
	snow: Color3?,
	scatter: { string },
}

-- high = height in pixels, wide = width as share of the height, step = pixels from top to top.
local function ridge(light, dark, base, high: Range, wide: Range, step: number): Ridge
	return { light = light, dark = dark, base = base, high = high, wide = wide, step = step }
end

-- In the order of the road.
local BIOMES: { Biome } = {
	{
		sky = rgb(204, 96, 60),
		ground = rgb(52, 45, 56),
		haze = rgb(130, 88, 112),
		far = ridge(rgb(122, 82, 118), rgb(66, 48, 88), rgb(104, 60, 84), { 90, 170 }, { 1.5, 2.1 }, 96),
		near = ridge(rgb(60, 48, 76), rgb(32, 28, 50), rgb(40, 34, 50), { 46, 96 }, { 1.5, 2.1 }, 84),
		snow = rgb(206, 196, 226),
		scatter = { "pine", "pine", "pine", "rock" },
	},
	{
		sky = rgb(74, 150, 176),
		ground = rgb(74, 104, 136),
		haze = rgb(150, 196, 222),
		far = ridge(rgb(140, 180, 214), rgb(60, 88, 138), rgb(86, 118, 152), { 100, 172 }, { 1.1, 1.6 }, 84),
		near = ridge(rgb(84, 118, 156), rgb(42, 60, 96), rgb(62, 88, 118), { 40, 84 }, { 1.5, 2.2 }, 80),
		snow = rgb(232, 244, 255),
		scatter = { "snowPine", "snowPine", "floe", "ice", "floe" },
	},
	{
		sky = rgb(224, 66, 30),
		ground = rgb(52, 32, 36),
		haze = rgb(150, 62, 44),
		far = ridge(rgb(126, 54, 50), rgb(60, 28, 40), rgb(126, 46, 38), { 84, 160 }, { 1.8, 2.5 }, 112),
		near = ridge(rgb(70, 38, 42), rgb(34, 21, 29), rgb(44, 27, 32), { 44, 96 }, { 1.7, 2.3 }, 88),
		scatter = { "burnt", "lavaRock", "rock", "burnt", "lavaRock" },
	},
	{
		sky = rgb(128, 70, 214),
		ground = rgb(48, 39, 72),
		haze = rgb(122, 88, 186),
		far = ridge(rgb(112, 84, 172), rgb(50, 38, 94), rgb(82, 56, 134), { 100, 184 }, { 0.5, 0.85 }, 58),
		near = ridge(rgb(66, 51, 106), rgb(32, 26, 58), rgb(40, 32, 62), { 56, 120 }, { 0.5, 0.85 }, 58),
		scatter = { "column", "grave", "deadTree", "violet", "grave" },
	},
	{
		sky = rgb(84, 146, 74),
		ground = rgb(35, 54, 43),
		haze = rgb(98, 142, 94),
		far = ridge(rgb(68, 100, 78), rgb(34, 56, 50), rgb(66, 98, 66), { 46, 84 }, { 3, 4.4 }, 120),
		near = ridge(rgb(42, 66, 52), rgb(22, 37, 34), rgb(30, 47, 39), { 26, 48 }, { 3.6, 5 }, 120),
		scatter = { "pool", "swampTree", "mushroom", "pool", "swampTree" },
	},
	{
		sky = rgb(255, 178, 78),
		ground = rgb(138, 96, 58),
		haze = rgb(236, 178, 104),
		far = ridge(rgb(222, 158, 90), rgb(134, 84, 64), rgb(206, 138, 80), { 46, 78 }, { 4, 5.6 }, 128),
		near = ridge(rgb(176, 120, 70), rgb(98, 64, 52), rgb(124, 86, 54), { 24, 44 }, { 5.4, 7 }, 128),
		scatter = { "dune", "palm", "sandColumn", "dune", "obelisk" },
	},
	{
		sky = rgb(36, 158, 184),
		ground = rgb(26, 33, 52),
		haze = rgb(52, 138, 158),
		far = ridge(rgb(56, 124, 146), rgb(18, 34, 54), rgb(28, 72, 92), { 96, 188 }, { 0.34, 0.62 }, 52),
		near = ridge(rgb(36, 60, 82), rgb(14, 18, 32), rgb(20, 26, 42), { 60, 136 }, { 0.34, 0.62 }, 54),
		scatter = { "void", "spike", "rock", "void", "spike" },
	},
}
local END_SKY, END_GROUND = rgb(190, 24, 62), rgb(30, 14, 28)

-- A band of colour that changes from place to place along the whole land.
local function strip(
	parent: Frame,
	land: Land,
	factor: number,
	props: Kit.Props,
	colors: { Color3 },
	last: Color3
)
	local from, to = -SPILL, land.width * factor + SPILL
	local points = { ColorSequenceKeypoint.new(0, colors[1]) }
	for i, place in land.places do
		table.insert(points, ColorSequenceKeypoint.new((place.X * factor - from) / (to - from), colors[i]))
	end
	table.insert(points, ColorSequenceKeypoint.new((land.width * factor + 60 - from) / (to - from), last))
	table.insert(points, ColorSequenceKeypoint.new(1, last))
	props.BackgroundColor3 = Kit.colors.white
	props.Parent = parent
	Kit.make("UIGradient", { Color = ColorSequence.new(points), Parent = Kit.make("Frame", props) })
end

local function each(field: string): { Color3 }
	local colors = {}
	for i, biome in BIOMES do
		colors[i] = (biome :: any)[field]
	end
	return colors
end

-- Where the land of place i starts and ends, in the pixels of a layer.
local function span(land: Land, i: number, factor: number): (number, number)
	local here = land.places[i]
	local before, after = land.places[i - 1], land.places[i + 1]
	return if before then (before.X + here.X) / 2 * factor else -SPILL,
		if after then (here.X + after.X) / 2 * factor else land.width * factor + SPILL
end

local function group(layer: Frame, scroll, factor: number, from: number, to: number): Frame
	local frame =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = layer })
	scroll.cull(frame, factor, from, to)
	return frame
end

local function disc(parent: Instance, x: number, y: number, size: number, top: Color3, bottom: Color3): Frame
	local frame = Scene.gradient({
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, x, y, 0),
		Size = UDim2.fromOffset(size, size),
		Parent = parent,
	}, { top, bottom })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = frame })
	return frame
end

-- Dark most of the time, then a sudden flash.
local function flicker(instance: Instance, time: number, goal)
	if not GuiService.ReducedMotionEnabled then
		local info = TweenInfo.new(time, Enum.EasingStyle.Exponential, Enum.EasingDirection.In, -1, true)
		TweenService:Create(instance, info, goal):Play()
	end
end

-- Crooked strokes of lightning that flash together with the clouds.
local function lightning(parent: Instance, x: number, side: number, time: number)
	local flash = shine(parent, x, 0.12, 0, 420, 300, rgb(180, 130, 255), 0.8)
	flicker(flash, time, { ImageTransparency = 0.2 })
	for _, piece in
		{ { 0, 0, 50, 16, 4 }, { 8, 40, 44, -30, 3 }, { -2, 76, 50, 22, 3 }, { 18, 74, 30, -46, 2 } }
	do
		local bolt = WorldScenery.part(
			parent,
			x + piece[1] * side,
			0.02,
			44 + piece[2],
			piece[5],
			piece[3],
			rgb(228, 208, 255),
			piece[4] * side
		)
		bolt.BackgroundTransparency = 0.82
		flicker(bolt, time, { BackgroundTransparency = 0 })
	end
end

local function drawSky(layer: Frame, land: Land, scroll)
	local places = land.places
	strip(layer, land, SKY, {
		Name = "Sky",
		Position = UDim2.fromOffset(-SPILL, -BLEED),
		Size = UDim2.new(0, land.width * SKY + 2 * SPILL, FOOT, BLEED),
	}, each("sky"), END_SKY)
	Scene.gradient({
		Name = "Night",
		Position = UDim2.fromOffset(-SPILL, -BLEED),
		Size = UDim2.new(0, land.width * SKY + 2 * SPILL, FOOT, BLEED),
		Parent = layer,
	}, { rgb(6, 7, 18), rgb(10, 11, 28), rgb(20, 16, 42) }, { 0, 0.06, 0.3, 0.66, 1 })
	local random = Random.new(3)
	for _ = 1, 70 do
		local size = random:NextInteger(2, 4)
		local x = random:NextNumber(-SPILL * 0.6, land.width * SKY + SPILL * 0.8)
		local star = Kit.make("Frame", {
			Name = "Star",
			Position = UDim2.new(0, x, random:NextNumber(-0.06, 0.19), 0),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = rgb(206, 214, 255),
			BackgroundTransparency = random:NextNumber(0.2, 0.75),
			Parent = layer,
		})
		scroll.cull(star, SKY, x, x)
	end

	local function at(i: number, reach: number): (Frame, number)
		local x = places[i].X * SKY
		return group(layer, scroll, SKY, x - reach, x + reach), x
	end
	local moon, x = at(1, 300)
	shine(moon, x + 60, 0.1, 0, 520, 520, rgb(150, 170, 230), 0.45)
	disc(moon, x + 60, 0.1, 66, rgb(244, 246, 255), rgb(140, 150, 196))

	local aurora
	aurora, x = at(2, 300)
	for i = -2, 2 do
		local curtain = Scene.gradient({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0, x + i * 66, -0.05, 14 * math.abs(i)),
			Size = UDim2.new(0, 92, 0.3, 0),
			Rotation = 10 + i * 4,
			Parent = aurora,
		}, { rgb(120, 130, 255), rgb(80, 240, 210), rgb(110, 255, 170) }, { 1, 0.62, 0.5, 1 })
		Scene.loop(curtain, 6 + math.abs(i), { Position = curtain.Position + UDim2.fromOffset(34, 8) }, true)
	end

	local fire
	fire, x = at(3, 340)
	shine(fire, x, HORIZON, 0, 760, 300, rgb(255, 80, 30), 0.35)
	for i = 0, 2 do
		local cloud = Scene.image("smoke", {
			Position = UDim2.new(0, x - 130 + i * 130, 0.07 + (i % 2) * 0.05, 0),
			Size = UDim2.fromOffset(330, 110),
			ImageColor3 = rgb(74, 30, 34),
			ImageTransparency = 0.2,
			Parent = fire,
		})
		Scene.loop(cloud, 12 + i * 3, { Position = cloud.Position + UDim2.fromOffset(40, 0) }, true)
	end

	local storm
	storm, x = at(4, 360)
	for i = 0, 3 do
		local cloud = Scene.image("smoke", {
			Position = UDim2.new(0, x - 200 + i * 130, 0.03 + (i % 2) * 0.05, 0),
			Size = UDim2.fromOffset(380, 130),
			ImageColor3 = rgb(86, 58, 146),
			ImageTransparency = 0.15,
			Parent = storm,
		})
		Scene.loop(cloud, 8 + i * 2, { Position = cloud.Position + UDim2.fromOffset(46, 0) }, true)
	end
	lightning(storm, x - 96, 1, 2.6)
	lightning(storm, x + 118, -1, 3.7)

	local sick
	sick, x = at(5, 320)
	shine(sick, x - 40, 0.13, 0, 420, 420, rgb(150, 220, 120), 0.45)
	disc(sick, x - 40, 0.13, 54, rgb(214, 236, 170), rgb(112, 156, 96)).BackgroundTransparency = 0.15

	local desert
	desert, x = at(6, 420)
	shine(desert, x, 0.2, 0, 900, 620, rgb(255, 170, 70), 0.15)
	disc(desert, x, 0.2, 148, rgb(255, 246, 206), rgb(255, 170, 70))

	local rift
	rift, x = at(7, 700)
	shine(rift, x + 230, 0.16, 0, 760, 460, rgb(255, 30, 70), 0.3)
	shine(rift, x + 10, 0.13, 0, 560, 560, rgb(60, 230, 255), 0.05)
	local eclipse = disc(rift, x + 10, 0.13, 118, rgb(6, 7, 14), rgb(10, 16, 28))
	Kit.make("UIStroke", { Color = rgb(170, 248, 255), Thickness = 3, Parent = eclipse })
	-- The sky itself is torn open.
	for i, crack in { { 90, 0.04, 200, 0.3, 14 }, { 150, 0.09, 330, 0.2, -10 } } do
		local tear = Scene.gradient({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, x + crack[1], crack[2] + 0.02, 0),
			Size = UDim2.fromOffset(crack[3], 7),
			Rotation = crack[5],
			Parent = rift,
		}, { rgb(255, 214, 220), rgb(255, 40, 84) }, { 1, 0, 0.1, 1 }, 0)
		Scene.loop(tear, 1.4 + i * 0.5, { Size = UDim2.fromOffset(crack[3], 3) }, true)
	end
end

-- Every ridge is a row of tops with a shoulder of another size against it, so no two look alike.
local function drawRidge(layer: Frame, land: Land, scroll, factor: number, field: string, i: number)
	local biome = BIOMES[i]
	local shape: Ridge = (biome :: any)[field]
	local isFar = field == "far"
	local random = Random.new(i * 7 + (if isFar then 1 else 2))
	local from, to = span(land, i, factor)
	local x = from + shape.step / 2
	local foot, sink = if isFar then HORIZON + 0.05 else FOOT, 4
	while x < to do
		local box = group(layer, scroll, factor, x - 200, x + 200)
		for _ = 1, 3 do -- a few tops per box: less to hide and show
			if x >= to then
				break
			end
			local high = random:NextNumber(shape.high[1], shape.high[2])
			local wide = high * random:NextNumber(shape.wide[1], shape.wide[2])
			local side = if random:NextNumber() > 0.5 then 1 else -1
			local at = x + random:NextNumber(-0.25, 0.25) * shape.step
			peak(
				box,
				at + side * wide * 0.3,
				foot,
				sink,
				wide * 0.8,
				high * 0.62,
				shape.light:Lerp(shape.base, 0.35),
				shape.dark:Lerp(shape.base, 0.35),
				shape.base
			)
			peak(box, at, foot, sink, wide, high, shape.light, shape.dark, shape.base)
			if biome.snow and high > (shape.high[1] + shape.high[2]) / 2 and (isFar or i == 2) then
				-- The same shape, only the top: a cap that follows both slopes.
				local snow = biome.snow
				peak(
					box,
					at,
					foot,
					sink - high * 0.72,
					wide * 0.28,
					high * 0.28,
					snow,
					snow:Lerp(shape.dark, 0.6),
					shape.light
				)
			end
			x += shape.step
		end
	end
end

-- The one thing on the horizon that says where you are.
local function landmark(layer: Frame, land: Land, scroll, i: number)
	local x = land.places[i].X * FAR
	local box = group(layer, scroll, FAR, x - 300, x + 300)
	local foot = HORIZON + 0.05
	if i == 3 then
		peak(box, x - 60, foot, 4, 300, 168, rgb(120, 50, 48), rgb(56, 26, 38), rgb(126, 46, 38))
		shine(box, x - 60, foot, -166, 190, 150, rgb(255, 120, 40), 0)
		-- Lava streams, each from bend to bend and thinner on the way down.
		for _, stream in
			{
				{ { 0, -164 }, { -5, -118 }, { 9, -72 }, { 2, -26 } },
				{ { -2, -146 }, { -34, -100 }, { -50, -48 } },
				{ { 4, -138 }, { 30, -96 }, { 38, -56 } },
			}
		do
			for n = 2, #stream do
				local dx, dy = stream[n][1] - stream[n - 1][1], stream[n][2] - stream[n - 1][2]
				Scene.gradient({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(
						0,
						x - 60 + stream[n - 1][1] + dx / 2,
						foot,
						stream[n - 1][2] + dy / 2
					),
					Size = UDim2.fromOffset(9 - n * 1.5, math.sqrt(dx * dx + dy * dy) + 4),
					Rotation = math.deg(math.atan2(dy, dx)) - 90,
					Parent = box,
				}, {
					rgb(255, 214, 110):Lerp(rgb(255, 70, 30), (n - 2) / 2),
					rgb(255, 214, 110):Lerp(rgb(230, 50, 26), (n - 1) / 2.5),
				})
			end
		end
	elseif i == 5 then
		for _, tree in { { -190, 90 }, { -120, 64 }, { 90, 100 }, { 170, 72 } } do
			WorldScenery.bare(box, x + tree[1], foot, tree[2], rgb(30, 50, 44), Random.new(tree[2]))
		end
	elseif i == 6 then
		for _, tomb in { { -150, 290, 150 }, { 40, 210, 112 }, { 150, 150, 78 } } do
			peak(
				box,
				x + tomb[1],
				foot,
				4,
				tomb[2],
				tomb[3],
				rgb(240, 180, 108),
				rgb(120, 74, 60),
				rgb(206, 138, 80)
			)
		end
	end
end

-- The colour of the ground at land x, the same mix as the strip shows there.
local function groundAt(land: Land, x: number): Color3
	local places = land.places
	for i = 2, #places do
		if x < places[i].X then
			local share = math.clamp((x - places[i - 1].X) / (places[i].X - places[i - 1].X), 0, 1)
			return BIOMES[i - 1].ground:Lerp(BIOMES[i].ground, share)
		end
	end
	return BIOMES[#places].ground
end

local function drawGround(layer: Frame, land: Land, scroll)
	strip(layer, land, 1, {
		Name = "Ground",
		Position = UDim2.new(0, -SPILL, FOOT, 0),
		Size = UDim2.new(0, land.width + 2 * SPILL, 1 - FOOT, BLEED),
	}, each("ground"), END_GROUND)
	-- Low swells, so the land is not a flat floor.
	local random = Random.new(21)
	for x = -SPILL / 2, land.width + SPILL / 2, 74 do
		local y = random:NextNumber(FOOT + 0.07, 1.04)
		local w = random:NextNumber(260, 460) * (0.6 + y * 0.5)
		local here = groundAt(land, x)
		local swell = group(layer, scroll, 1, x - w / 2, x + w / 2)
		swell.ZIndex = math.floor(y * 20) -- the near ones in front
		peak(
			swell,
			x,
			y,
			0,
			w,
			w * 0.11,
			here:Lerp(Kit.colors.white, 0.1),
			here:Lerp(Kit.colors.ink, 0.35),
			here
		)
	end
	Scene.gradient({
		Name = "Depth",
		ZIndex = FRONT - 1,
		Position = UDim2.new(0, -SPILL, FOOT, 0),
		Size = UDim2.new(0, land.width + 2 * SPILL, 1 - FOOT, BLEED),
		Parent = layer,
	}, { rgb(12, 12, 20), rgb(10, 10, 16) }, { 0.35, 0.96, 0.94, 0.75, 0.4 })
end

local function drawMist(layer: Frame, land: Land, scroll, i: number)
	local from, to = span(land, i, 1)
	from, to = math.max(from, -200), math.min(to, land.width + 300)
	for x = from + 120, to, 330 do
		local haze = Scene.image("smoke", {
			Position = UDim2.new(0, x, FOOT - 0.015, 0),
			Size = UDim2.fromOffset(620, 110),
			ImageColor3 = BIOMES[i].haze,
			ZIndex = FRONT,
			ImageTransparency = 0.55,
			Parent = layer,
		})
		scroll.cull(haze, 1, x - 310, x + 350)
		Scene.loop(haze, 9 + x % 5, { Position = UDim2.new(0, x + 40, FOOT - 0.02, 0) }, true)
	end
end

local function scatter(layer: Frame, land: Land, scroll, i: number, taken: { Vector2 })
	local biome = BIOMES[i]
	local from, to = span(land, i, 1)
	from, to = math.max(from, -160), math.min(to, land.places[#land.places].X + 170)
	local random = Random.new(40 + i)
	local spots = {}
	local function isFree(x: number, y: number): boolean
		for _, place in land.places do
			if math.abs(place.X - x) < 165 and y > place.Y - 0.3 and y < place.Y + 0.17 then
				return false
			end
		end
		for t = 1, #land.road.points, 0.125 do
			local at = WorldRoad.at(land.road, t)
			if math.abs(at.X - x) < 62 and math.abs(at.Y - y) < 0.05 then
				return false
			end
		end
		for _, spot in taken do
			if math.abs(spot.X - x) < 74 and math.abs(spot.Y - y) < 0.09 then
				return false
			end
		end
		return true
	end
	for _ = 1, 90 do
		local x, y = random:NextNumber(from, to), random:NextNumber(FOOT + 0.04, 1.02)
		if #spots < 13 and isFree(x, y) then
			table.insert(spots, Vector2.new(x, y))
			table.insert(taken, Vector2.new(x, y))
		end
	end
	-- From back to front.
	table.sort(spots, function(a, b)
		return a.Y < b.Y
	end)
	local box = group(layer, scroll, 1, from - 60, to + 60)
	box.ZIndex = FRONT
	if WorldScenery.features[i] then
		WorldScenery.features[i](box, land.places[i], land.width)
	end
	for n, spot in spots do
		local kind = biome.scatter[(n - 1) % #biome.scatter + 1]
		WorldScenery.paint[kind](
			box,
			spot.X,
			spot.Y,
			30 + spot.Y * 48,
			random,
			biome.near.light,
			biome.near.dark
		)
	end
end

-- Paints in the background, one place per frame, so joining the game does not stutter.
function WorldLand.draw(ground: Frame, scroll, land: Land, bleed: GuiObject)
	bleed.BackgroundColor3 = rgb(10, 10, 16)
	bleed.ZIndex = -5
	local sky = scroll.layer(SKY, -4)
	local far = scroll.layer(FAR, -3)
	local near = scroll.layer(NEAR, -2)
	drawGround(ground, land, scroll)
	task.spawn(function()
		drawSky(sky, land, scroll)
		local taken = {}
		for i in land.places do
			landmark(far, land, scroll, i)
			drawRidge(far, land, scroll, FAR, "far", i)
			drawRidge(near, land, scroll, NEAR, "near", i)
			scatter(ground, land, scroll, i, taken)
			drawMist(ground, land, scroll, i)
			scroll.refresh()
			task.wait()
		end
	end)
end

return WorldLand
