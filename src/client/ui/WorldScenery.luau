-- What stands on the land of the world map: trees, ice, ruins, pools, crystals and the few big things that belong to
-- one place. Low poly, painted with triangles.
local Kit = require(script.Parent.Kit)
local Scene = require(script.Parent.Scene)
local WorldRoad = require(script.Parent.WorldRoad)

local WorldScenery = {}

WorldScenery.FOOT = 0.37 -- where the ground starts, as share of the height
WorldScenery.SPILL = 900 -- drawn past both ends, for wide screens and the space behind the panel
WorldScenery.BLEED = 160 -- above and below the safe area

local rgb = Color3.fromRGB
local FOOT, SPILL, BLEED = WorldScenery.FOOT, WorldScenery.SPILL, WorldScenery.BLEED
type Painter = (Instance, number, number, number, Random, Color3, Color3) -> ()

local function part(
	parent: Instance,
	x: number,
	y: number,
	dy: number,
	w: number,
	h: number,
	color: Color3,
	turn
)
	return Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0, x, y, dy),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		Rotation = turn or 0,
		Parent = parent,
	})
end

-- A lit and a dark side with the top above x, standing on y.
local function peak(
	parent: Instance,
	x: number,
	y: number,
	dy: number,
	w: number,
	h: number,
	light,
	dark,
	base
)
	local left = math.floor(w * 0.44)
	Scene.slope(parent, UDim2.new(0, x - left, y, dy - h), left, h, true, light, base)
	Scene.slope(parent, UDim2.new(0, x, y, dy - h), w - left, h, false, dark, base)
end

-- A flat stone, floe or pool: a long hexagon lying on the ground.
local function slab(
	parent: Instance,
	x: number,
	y: number,
	dy: number,
	w: number,
	h: number,
	top: Color3,
	bottom
)
	local side, middle = math.floor(w * 0.26), top:Lerp(bottom, 0.5)
	local left, right = x - w / 2, x + w / 2 - side
	Scene.gradient({
		Position = UDim2.new(0, left + side - 1, y, dy - h / 2),
		Size = UDim2.fromOffset(right - left - side + 2, h),
		Parent = parent,
	}, { top, bottom })
	Scene.slope(parent, UDim2.new(0, left, y, dy - h / 2), side, h / 2, true, top, middle)
	Scene.slope(parent, UDim2.new(0, right, y, dy - h / 2), side, h / 2, false, top, middle)
	-- Turned half around, these two close the lower half.
	Scene.slope(parent, UDim2.new(0, left, y, dy), side, h / 2, false, bottom, middle).Rotation = 180
	Scene.slope(parent, UDim2.new(0, right, y, dy), side, h / 2, true, bottom, middle).Rotation = 180
end

local function shine(
	parent: Instance,
	x: number,
	y: number,
	dy: number,
	w: number,
	h: number,
	color,
	fade: number
)
	return Scene.image("glow", {
		Position = UDim2.new(0, x, y, dy),
		Size = UDim2.fromOffset(w, h),
		ImageColor3 = color,
		ImageTransparency = fade,
		Parent = parent,
	})
end

local function pine(parent, x: number, y: number, size: number, light: Color3, dark: Color3, snow: Color3?)
	for tier = 0, 2 do
		local w, h = size * (0.38 + tier * 0.16), size * 0.46
		local top = -size + tier * size * 0.27
		Scene.slope(parent, UDim2.new(0, x - w / 2, y, top), w / 2, h, true, snow or light, dark)
		Scene.slope(parent, UDim2.new(0, x, y, top), w / 2, h, false, if snow then light else dark, dark)
	end
end

local function bare(parent, x: number, y: number, size: number, color: Color3, random: Random)
	local lean = random:NextNumber(-7, 7)
	part(parent, x, y, 0, size * 0.1, size * 0.62, color, lean)
	for i, branch in
		{
			{ -0.13, -0.44, 0.42, -48 },
			{ 0.14, -0.36, 0.36, 52 },
			{ -0.03, -0.55, 0.4, -14 },
			{ 0.09, -0.56, 0.32, 24 },
		}
	do
		local width = math.max(size * (0.06 - i * 0.006), 2)
		part(parent, x + branch[1] * size, y, branch[2] * size, width, branch[3] * size, color, branch[4])
	end
end

local function shards(parent, x: number, y: number, size: number, light: Color3, dark: Color3)
	shine(parent, x, y, -size * 0.3, size * 2.6, size * 1.6, light, 0.72)
	for _, shard in { { -0.24, 0.55 }, { 0.22, 0.7 }, { 0, 1 } } do
		peak(parent, x + shard[1] * size, y, 0, size * 0.3, size * shard[2], light, dark, dark)
	end
end

local function column(parent, x: number, y: number, size: number, light: Color3, dark: Color3, random: Random)
	local height = size * random:NextNumber(0.5, 1)
	local shaft = Scene.gradient({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0, x, y, 0),
		Size = UDim2.fromOffset(size * 0.24, height),
		Rotation = random:NextNumber(-5, 5),
		Parent = parent,
	}, { light, dark }, nil, 0)
	shaft.Name = "Column"
	part(parent, x, y, 2, size * 0.38, size * 0.12, dark)
	part(parent, x, y, -height + 4, size * 0.34, size * 0.09, light)
	peak(parent, x + size * 0.4, y, 3, size * 0.36, size * 0.2, light, dark, dark)
end

local PAINT: { [string]: Painter } = {}
WorldScenery.paint = PAINT

function PAINT.pine(parent, x, y, size)
	pine(parent, x, y, size, rgb(48, 60, 74), rgb(22, 28, 42))
end

function PAINT.snowPine(parent, x, y, size)
	pine(parent, x, y, size, rgb(70, 98, 128), rgb(28, 44, 70), rgb(196, 220, 240))
end

function PAINT.rock(parent, x, y, size, _, light, dark)
	light = light:Lerp(Kit.colors.white, 0.12)
	peak(parent, x, y, 0, size * 0.8, size * 0.36, light, dark, dark)
	peak(parent, x + size * 0.36, y, 2, size * 0.5, size * 0.2, light, dark, dark)
end

-- Black water with drifting ice.
function PAINT.floe(parent, x, y, size)
	slab(parent, x, y, 0, size * 2.5, size * 0.56, rgb(30, 54, 88), rgb(38, 72, 112))
	for _, ice in { { -0.42, -0.03, 1, 0.24 }, { 0.5, 0.06, 0.66, 0.18 } } do
		local at, w, h = x + ice[1] * size, ice[3] * size, ice[4] * size
		slab(parent, at, y, ice[2] * size, w, h, rgb(232, 244, 254), rgb(176, 204, 230))
	end
end

function PAINT.ice(parent, x, y, size)
	shards(parent, x, y, size * 0.7, rgb(190, 232, 255), rgb(62, 118, 178))
end

function PAINT.burnt(parent, x, y, size, random)
	shine(parent, x, y, 0, size * 1.6, size * 0.6, rgb(255, 90, 30), 0.66)
	bare(parent, x, y, size, rgb(22, 15, 19), random)
end

function PAINT.lavaRock(parent, x, y, size)
	shine(parent, x, y, 0, size * 2.4, size, rgb(255, 90, 30), 0.45)
	slab(parent, x, y, 0, size * 1.7, size * 0.34, rgb(255, 196, 90), rgb(236, 74, 26))
	peak(parent, x, y, 2, size * 0.8, size * 0.42, rgb(116, 58, 50), rgb(38, 22, 28), rgb(110, 40, 28))
	peak(
		parent,
		x + size * 0.34,
		y,
		5,
		size * 0.46,
		size * 0.22,
		rgb(96, 48, 44),
		rgb(34, 20, 26),
		rgb(90, 34, 26)
	)
end

function PAINT.column(parent, x, y, size, random)
	column(parent, x, y, size, rgb(128, 112, 168), rgb(42, 34, 64), random)
end

function PAINT.grave(parent, x, y, size, random)
	for i = 0, 1 do
		local w, h = size * 0.26, size * (0.3 + i * 0.08)
		local at, dy = x + i * size * 0.44, i * 6
		local stone = part(parent, at, y, dy, w, h, rgb(112, 98, 150), random:NextNumber(-9, 9))
		Kit.make("UIGradient", {
			Color = ColorSequence.new(Kit.colors.white, rgb(92, 84, 110)),
			Rotation = 60,
			Parent = stone,
		})
		-- A pointed top and a heap of earth.
		Scene.slope(
			stone,
			UDim2.fromOffset(0, -w * 0.4),
			w / 2,
			w * 0.4,
			true,
			rgb(112, 98, 150),
			rgb(112, 98, 150)
		)
		Scene.slope(
			stone,
			UDim2.fromOffset(w / 2, -w * 0.4),
			w / 2,
			w * 0.4,
			false,
			rgb(70, 60, 98),
			rgb(70, 60, 98)
		)
		peak(parent, at, y, dy + 3, size * 0.5, size * 0.1, rgb(66, 54, 96), rgb(30, 24, 48), rgb(34, 28, 54))
	end
end

function PAINT.deadTree(parent, x, y, size, random)
	bare(parent, x, y, size, rgb(24, 19, 38), random)
end

function PAINT.violet(parent, x, y, size)
	shards(parent, x, y, size * 0.75, rgb(196, 146, 255), rgb(78, 42, 146))
end

function PAINT.pool(parent, x, y, size, random)
	slab(parent, x, y, 0, size * 2.8, size * 0.56, rgb(18, 30, 27), rgb(24, 38, 32))
	slab(parent, x, y, 3, size * 2.5, size * 0.42, rgb(40, 74, 56), rgb(74, 120, 70))
	for _, leaf in { { -0.55, -0.02, 0.4 }, { 0.36, 0.09, 0.5 } } do
		local w = leaf[3] * size
		slab(
			parent,
			x + leaf[1] * size,
			y,
			leaf[2] * size + 3,
			w,
			w * 0.3,
			rgb(150, 196, 96),
			rgb(86, 138, 66)
		)
	end
	for i = 0, 3 do
		local height = size * random:NextNumber(0.3, 0.55)
		part(parent, x - size * (1.2 - i * 0.08), y, 4, 3, height, rgb(88, 122, 66), (i - 1) * 6)
	end
end

function PAINT.swampTree(parent, x, y, size, random)
	size *= 1.3
	-- Roots like claws, half out of the water.
	peak(parent, x, y, 3, size * 0.5, size * 0.2, rgb(28, 40, 35), rgb(14, 21, 20), rgb(18, 26, 24))
	bare(parent, x, y, size, rgb(19, 28, 25), random)
	for _, moss in
		{ { -0.27, -0.66, 0.26 }, { -0.16, -0.72, 0.18 }, { 0.25, -0.56, 0.3 }, { 0.16, -0.5, 0.2 } }
	do
		Scene.gradient({
			Position = UDim2.new(0, x + moss[1] * size, y, moss[2] * size),
			Size = UDim2.fromOffset(4, moss[3] * size),
			Parent = parent,
		}, { rgb(104, 142, 84) }, { 0, 1 })
	end
end

function PAINT.mushroom(parent, x, y, size)
	shine(parent, x, y, -size * 0.3, size * 2, size * 1.4, rgb(70, 255, 200), 0.55)
	for _, cap in { { 0.3, 0.4, 0.36 }, { -0.28, 0.32, 0.3 }, { 0, 0.66, 0.54 } } do
		local at, w = x + cap[1] * size, cap[3] * size
		part(parent, at, y, 0, size * 0.07, cap[2] * size, rgb(150, 176, 150))
		peak(
			parent,
			at,
			y,
			-cap[2] * size + w * 0.3,
			w,
			w * 0.46,
			rgb(150, 255, 220),
			rgb(40, 140, 126),
			rgb(32, 116, 106)
		)
	end
end

function PAINT.dune(parent, x, y, size)
	peak(parent, x, y, 0, size * 4, size * 0.42, rgb(212, 156, 94), rgb(112, 75, 52), rgb(134, 93, 57))
end

function PAINT.palm(parent, x, y, size)
	size *= 1.2
	part(parent, x, y, 0, size * 0.09, size * 0.5, rgb(84, 56, 40), 6)
	part(parent, x + size * 0.05, y, -size * 0.42, size * 0.07, size * 0.42, rgb(96, 64, 44), 3)
	local top = x + size * 0.07
	for _, leaf in
		{
			{ -0.24, 0.02, -24 },
			{ -0.17, -0.09, 24 },
			{ 0.17, -0.09, -24 },
			{ 0.24, 0.02, 24 },
			{ 0, -0.14, 80 },
		}
	do
		local w = size * 0.42
		local frond = Scene.gradient({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, top + leaf[1] * size, y, -size * 0.84 + leaf[2] * size),
			Size = UDim2.fromOffset(if leaf[1] == 0 then w * 0.6 else w, size * 0.08),
			Rotation = leaf[3],
			Parent = parent,
		}, { rgb(140, 126, 66), rgb(78, 70, 44) })
		Kit.corner(3).Parent = frond
	end
end

function PAINT.sandColumn(parent, x, y, size, random)
	column(parent, x, y, size * 1.1, rgb(230, 176, 112), rgb(98, 64, 48), random)
end

function PAINT.obelisk(parent, x, y, size)
	local w, h = size * 0.24, size * 1.05
	peak(parent, x, y, 3, size * 0.7, size * 0.16, rgb(212, 156, 94), rgb(112, 75, 52), rgb(134, 93, 57))
	part(parent, x - w / 4, y, 0, w / 2, h, rgb(232, 180, 116))
	part(parent, x + w / 4, y, 0, w / 2, h, rgb(126, 82, 58))
	peak(parent, x, y, -h, w, w * 0.9, rgb(255, 232, 150), rgb(220, 150, 64), rgb(240, 180, 90))
	shine(parent, x, y, -h, size * 1.1, size * 1.1, rgb(255, 200, 90), 0.4)
end

function PAINT.void(parent, x, y, size)
	shards(parent, x, y, size * 0.85, rgb(130, 246, 255), rgb(16, 82, 112))
end

function PAINT.spike(parent, x, y, size)
	peak(parent, x, y, 0, size * 0.42, size * 1.3, rgb(60, 84, 112), rgb(12, 14, 26), rgb(18, 22, 38))
	peak(
		parent,
		x + size * 0.24,
		y,
		3,
		size * 0.3,
		size * 0.7,
		rgb(50, 70, 96),
		rgb(12, 14, 26),
		rgb(18, 22, 38)
	)
end

-- [place] = things that belong to one place and are too big to scatter.
WorldScenery.features = {
	[2] = function(box: Frame, at: Vector2, wide: number)
		for _, crack in
			{
				{
					Vector2.new(-190, 0.52),
					Vector2.new(-120, 0.55),
					Vector2.new(-90, 0.62),
					Vector2.new(-10, 0.66),
				},
				{
					Vector2.new(60, 0.86),
					Vector2.new(120, 0.8),
					Vector2.new(200, 0.83),
					Vector2.new(250, 0.78),
				},
			}
		do
			for i, point in crack do
				crack[i] = point + Vector2.new(at.X, 0)
			end
			WorldRoad.line({ Color3 = rgb(38, 64, 100), Thickness = 7, Parent = box }, crack, wide)
			WorldRoad.line({ Color3 = rgb(176, 214, 240), Thickness = 2, Parent = box }, crack, wide)
		end
	end,
	[3] = function(box: Frame, at: Vector2, wide: number)
		local river = {
			Vector2.new(at.X - 10, at.Y),
			Vector2.new(at.X + 96, 0.9),
			Vector2.new(at.X + 60, 0.99),
			Vector2.new(at.X + 150, 1.16),
		}
		shine(box, at.X + 90, 0.96, 0, 520, 240, rgb(255, 80, 30), 0.5)
		WorldRoad.line({ Color3 = rgb(34, 20, 24), Thickness = 34, Parent = box }, river, wide)
		WorldRoad.line({ Color3 = rgb(236, 74, 26), Thickness = 24, Parent = box }, river, wide)
		WorldRoad.line({ Color3 = rgb(255, 190, 84), Thickness = 9, Parent = box }, river, wide)
	end,
	[7] = function(box: Frame, at: Vector2, wide: number)
		-- The ground breaks off: past this line there is nothing.
		local edge, tall = at.X + 190, 760
		local void = rgb(7, 7, 14)
		Scene.slope(box, UDim2.new(0, edge - 90, FOOT, 0), 150, tall, true, void, void)
		Scene.gradient({
			Position = UDim2.new(0, edge + 60, FOOT, 0),
			Size = UDim2.new(0, SPILL * 2, 1, BLEED),
			Parent = box,
		}, { void })
		shine(box, edge + 250, 0.72, 0, 420, 620, rgb(255, 30, 70), 0.5)
		local cracks = {
			{
				Vector2.new(-250, 0.6),
				Vector2.new(-170, 0.66),
				Vector2.new(-130, 0.6),
				Vector2.new(-40, 0.65),
			},
			{ Vector2.new(-60, 0.97), Vector2.new(20, 0.93), Vector2.new(60, 0.99), Vector2.new(140, 0.9) },
			{ Vector2.new(60, 0.5), Vector2.new(120, 0.53), Vector2.new(150, 0.47), Vector2.new(214, 0.46) },
		}
		for _, crack in cracks do
			for i, point in crack do
				crack[i] = point + Vector2.new(at.X, 0)
			end
			WorldRoad.line({ Color3 = rgb(20, 76, 100), Thickness = 8, Parent = box }, crack, wide)
			WorldRoad.line({ Color3 = rgb(130, 246, 255), Thickness = 3, Parent = box }, crack, wide)
		end
		for i, island in { { 130, 0.56, 90 }, { 210, 0.8, 120 }, { 74, 0.93, 60 }, { 250, 0.46, 50 } } do
			local size = island[3]
			local rock = Kit.make("Frame", {
				Name = "Island",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, edge + island[1], island[2], 0),
				Size = UDim2.fromOffset(size, size),
				Parent = box,
			})
			local light, dark = rgb(48, 60, 86), rgb(14, 17, 30)
			for side = 0, 1 do
				-- Turned half around: the points hang down.
				local under = Scene.slope(
					rock,
					UDim2.fromOffset(side * size / 2, 0),
					size / 2,
					size * 0.7,
					side == 1,
					dark,
					light
				)
				under.Rotation = 180
			end
			peak(rock, size * 0.45, 0, 1, size * 0.34, size * 0.5, rgb(130, 246, 255), rgb(16, 82, 112), dark)
			Scene.loop(rock, 2.6 + i * 0.4, { Position = rock.Position + UDim2.fromOffset(0, -9) }, true)
		end
	end,
}

WorldScenery.peak, WorldScenery.shine, WorldScenery.bare, WorldScenery.part = peak, shine, bare, part

return WorldScenery
