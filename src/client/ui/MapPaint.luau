-- Painted pictures of the maps, shown as long as the 3D models of a diorama do not exist.
local Kit = require(script.Parent.Kit)
local Scene = require(script.Parent.Scene)

local MapPaint = {}

local rgb = Color3.fromRGB
-- Everything below is drawn in a box of 200 x 170 and scaled as a whole.
MapPaint.BOX = Vector2.new(200, 170)
local STONE, SHADE, DEEP = rgb(58, 54, 74), rgb(34, 32, 48), rgb(18, 18, 28)

local function block(box, x, y, w, h, color, bottom: Color3?)
	return Scene.gradient({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Parent = box,
	}, { color, bottom or DEEP })
end

local function roof(box, x, y, w, h, light, dark)
	local half = w / 2
	Scene.slope(box, UDim2.fromOffset(x, y), half, h, true, light, light)
	Scene.slope(box, UDim2.fromOffset(x + half, y), half, h, false, dark, dark)
end

local function lamp(box, x, y, w, h, color)
	Scene.image("glow", {
		Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w * 6, h * 5),
		ImageColor3 = color,
		ImageTransparency = 0.35,
		Parent = box,
	})
	Kit.make("Frame", {
		Name = "Lamp",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color:Lerp(Kit.colors.white, 0.35),
		Parent = box,
	})
end

local paint: { [string]: (Frame, Color3) -> () } = {}

function paint.SunnyVillage(box, color)
	block(box, 24, 88, 58, 62, STONE)
	roof(box, 14, 50, 78, 40, rgb(110, 58, 44), rgb(66, 34, 36))
	block(box, 112, 96, 66, 54, STONE)
	roof(box, 102, 60, 86, 38, rgb(104, 60, 48), rgb(60, 34, 38))
	block(box, 84, 50, 26, 100, rgb(72, 64, 78))
	roof(box, 78, 4, 38, 48, rgb(92, 52, 52), rgb(52, 30, 38))
	lamp(box, 44, 106, 12, 18, color)
	lamp(box, 136, 112, 12, 16, color)
	lamp(box, 92, 66, 9, 16, color)
end

function paint.FrozenHarbor(box, color)
	Scene.peak(box, 0.2, 0.9, 84, 74, rgb(150, 190, 220), rgb(62, 92, 130), rgb(40, 58, 92))
	Scene.peak(box, 0.86, 0.9, 70, 56, rgb(140, 184, 218), rgb(56, 86, 124), rgb(38, 56, 90))
	block(box, 88, 44, 28, 106, rgb(150, 158, 180), rgb(52, 60, 88))
	block(box, 88, 66, 28, 14, rgb(120, 40, 46), rgb(80, 28, 38))
	block(box, 88, 102, 28, 14, rgb(110, 38, 46), rgb(70, 26, 38))
	block(box, 82, 40, 40, 7, SHADE)
	roof(box, 84, 6, 36, 18, rgb(80, 84, 108), SHADE)
	lamp(box, 92, 24, 20, 16, rgb(255, 226, 150))
	Scene.gradient({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(112, 32),
		Size = UDim2.fromOffset(110, 14),
		Rotation = -8,
		Parent = box,
	}, { rgb(255, 236, 180) }, { 0.35, 1 }, 0)
	block(box, 10, 146, 180, 10, color, rgb(30, 60, 100)).BackgroundTransparency = 0.2
end

function paint.VolcanoPath(box, color)
	Scene.image("smoke", {
		Position = UDim2.fromOffset(104, 8),
		Size = UDim2.fromOffset(120, 84),
		ImageColor3 = rgb(90, 44, 48),
		ImageTransparency = 0.25,
		Parent = box,
	})
	Scene.peak(box, 0.2, 0.92, 90, 66, rgb(76, 46, 52), rgb(42, 28, 38), DEEP)
	Scene.peak(box, 0.52, 0.92, 176, 128, rgb(104, 58, 56), rgb(52, 32, 42), rgb(28, 18, 26))
	Scene.image("glow", {
		Position = UDim2.fromOffset(103, 34),
		Size = UDim2.fromOffset(150, 110),
		ImageColor3 = color,
		ImageTransparency = 0.1,
		Parent = box,
	})
	for i, crack in { { 102, 30, 6, 46, 4 }, { 92, 66, 5, 44, 20 }, { 116, 60, 5, 60, -16 } } do
		Scene.gradient({
			Name = "Lava" .. i,
			Position = UDim2.fromOffset(crack[1], crack[2]),
			Size = UDim2.fromOffset(crack[3], crack[4]),
			Rotation = crack[5],
			Parent = box,
		}, { rgb(255, 222, 130), color }, { 0, 0.9 })
	end
end

function paint.ShatteredCrown(box, color)
	block(box, 30, 100, 140, 52, STONE)
	for i, tower in { { 22, 62, 26 }, { 150, 74, 26 }, { 60, 46, 24 }, { 118, 38, 22 } } do
		block(box, tower[1], tower[2], tower[3], 152 - tower[2], if i % 2 == 0 then SHADE else STONE)
		roof(box, tower[1] - 5, tower[2] - 32, tower[3] + 10, 34, rgb(76, 58, 112), rgb(42, 32, 66))
	end
	block(box, 84, 34, 34, 118, rgb(74, 66, 96))
	roof(box, 78, -14, 46, 50, rgb(96, 70, 146), rgb(50, 36, 80))
	lamp(box, 97, 50, 8, 20, color)
	lamp(box, 31, 84, 6, 14, color)
	lamp(box, 160, 94, 6, 12, color)
	block(box, 90, 122, 22, 30, color:Lerp(DEEP, 0.4))
end

local function glow(box, x, y, w, h, color, fade: number)
	Scene.image("glow", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ImageColor3 = color,
		ImageTransparency = fade,
		Parent = box,
	})
end

-- Lit from the left: the same block twice, light and dark.
local function step(box, x, y, w, h, light, dark)
	local lit = math.floor(w * 0.46)
	block(box, x, y, lit, h, light, light:Lerp(DEEP, 0.3))
	block(box, x + lit, y, w - lit, h, dark, dark:Lerp(DEEP, 0.4))
end

local function round(frame: Frame)
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = frame })
end

function paint.BlackMire(box, color)
	local moss, stone, dark = rgb(84, 112, 72), rgb(76, 88, 78), rgb(36, 46, 44)
	glow(box, 100, 90, 300, 190, color, 0.55)
	-- Broken columns beside the stairs, one of them sinking.
	step(box, 10, 84, 14, 66, stone, dark)
	step(box, 7, 78, 20, 8, moss, dark)
	block(box, 178, 98, 13, 54, stone, dark).Rotation = 9
	step(box, 28, 118, 144, 34, stone, dark)
	step(box, 40, 98, 120, 22, rgb(88, 102, 88), dark)
	block(box, 52, 50, 96, 50, rgb(30, 38, 38))
	for i = 0, 3 do
		step(box, 54 + i * 26.5, 50, 13, 49, rgb(112, 126, 108), rgb(52, 64, 60))
	end
	step(box, 46, 42, 108, 10, moss, dark)
	roof(box, 44, 8, 112, 35, rgb(98, 112, 94), rgb(46, 58, 54))
	-- One eye above a door that breathes green light.
	lamp(box, 95, 26, 10, 8, color)
	block(box, 88, 98, 24, 54, rgb(120, 136, 114), rgb(40, 52, 48))
	lamp(box, 89, 66, 22, 33, color)
	for _, vine in
		{
			{ 50, 50, 26 },
			{ 66, 52, 16 },
			{ 122, 50, 34 },
			{ 143, 50, 20 },
			{ 38, 118, 20 },
			{ 160, 120, 18 },
		}
	do
		block(box, vine[1], vine[2], 4, vine[3], rgb(104, 150, 74), rgb(48, 80, 46))
	end
	round(block(box, -4, 144, 208, 22, rgb(62, 106, 72), rgb(18, 34, 34)))
	for _, ripple in { { 20, 151, 50 }, { 84, 155, 34 }, { 134, 150, 46 } } do
		round(block(box, ripple[1], ripple[2], ripple[3], 3, color, rgb(70, 140, 80)))
	end
end

function paint.SunTombs(box, color)
	local light, dark = rgb(226, 170, 98), rgb(126, 80, 56)
	glow(box, 100, 40, 330, 230, color, 0.3)
	for i = 0, 6 do
		local w, high = 176 - i * 23, i / 9
		step(
			box,
			100 - w / 2,
			132 - i * 17,
			w,
			18,
			light:Lerp(rgb(255, 220, 150), high),
			dark:Lerp(rgb(160, 104, 66), high)
		)
	end
	roof(box, 82, 6, 36, 25, rgb(255, 240, 180), rgb(255, 176, 60))
	glow(box, 100, 18, 130, 110, rgb(255, 224, 140), 0.15)
	-- Stairs in the sun up to a dark door.
	block(box, 90, 64, 20, 86, rgb(255, 216, 146), rgb(176, 118, 72))
	for i = 0, 7 do
		block(box, 90, 72 + i * 10, 20, 2, rgb(150, 98, 62), rgb(120, 78, 54))
	end
	block(box, 84, 44, 32, 24, rgb(206, 150, 88), rgb(120, 78, 54))
	lamp(box, 94, 50, 12, 18, color)
	for _, x in { 4, 178 } do
		step(box, x, 66, 16, 86, rgb(236, 184, 112), rgb(118, 76, 56))
		roof(box, x - 1, 50, 18, 17, rgb(255, 226, 140), rgb(206, 138, 60))
		for i = 0, 2 do
			lamp(box, x + 5, 82 + i * 18, 5, 8, color)
		end
	end
	round(block(box, -6, 144, 212, 18, rgb(206, 148, 86), rgb(110, 74, 52)))
end

function paint.AbyssGate(box, color)
	local light, dark = rgb(70, 82, 106), rgb(20, 22, 36)
	local middle, radius = Vector2.new(100, 80), 54
	glow(box, 116, 86, 330, 250, rgb(255, 30, 70), 0.45)
	glow(box, middle.X, middle.Y, 280, 260, color, 0.1)
	roof(box, 0, 44, 34, 108, light, dark)
	roof(box, 164, 26, 36, 126, light, dark)
	-- Horns all around the ring, longest at the top.
	for i = 0, 10 do
		local angle = math.rad(-200 + i * 22)
		local long = 20 + 20 * math.max(0, -math.sin(angle))
		local at = middle + Vector2.new(math.cos(angle), math.sin(angle)) * (radius + long / 2)
		local horn = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(at.X, at.Y),
			Size = UDim2.fromOffset(14, long),
			Rotation = math.deg(angle) + 90,
			Parent = box,
		})
		roof(horn, 0, 0, 14, long, rgb(96, 110, 138), dark)
	end
	local ring = Scene.gradient({
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(middle.X, middle.Y),
		Size = UDim2.fromOffset(radius * 2 - 14, radius * 2 - 14),
		Parent = box,
	}, { rgb(190, 252, 255), color, rgb(16, 74, 130) })
	round(ring)
	Kit.make("UIStroke", { Color = Kit.colors.white, Thickness = 13, Parent = ring }, {
		Kit.make("UIGradient", {
			Rotation = 50,
			Color = ColorSequence.new(rgb(112, 126, 156), rgb(22, 24, 40)),
		}),
	})
	glow(box, middle.X, middle.Y, 130, 130, Kit.colors.white, 0.35)
	for i = 0, 7 do
		local at = math.rad(i * 45 + 22)
		lamp(box, middle.X + math.cos(at) * radius - 2, middle.Y + math.sin(at) * radius - 3, 4, 6, color)
	end
	step(box, 34, 134, 132, 20, light, dark)
	step(box, 50, 122, 100, 14, rgb(86, 100, 126), dark)
	for _, shard in { { 16, 122, 14, 32 }, { 32, 134, 10, 20 }, { 158, 118, 16, 36 }, { 176, 134, 12, 20 } } do
		roof(box, shard[1], shard[2], shard[3], shard[4], rgb(170, 250, 255), rgb(26, 110, 150))
	end
end

-- Fills `frame`, which is `size` pixels high. `hidden` keeps only the dark shape.
function MapPaint.draw(frame: Frame, mapId: string, color: Color3, size: number, hidden: boolean?)
	local draw = paint[mapId]
	if not draw then
		return
	end
	local box = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(MapPaint.BOX.X, MapPaint.BOX.Y),
		Parent = frame,
	}, { Kit.make("UIScale", { Scale = size / MapPaint.BOX.Y }) })
	draw(box, color)
	if not hidden then
		return
	end
	for _, part in box:GetDescendants() do
		if part:IsA("UIGradient") then
			part.Color = ColorSequence.new(rgb(26, 28, 44), rgb(14, 15, 24))
		elseif part:IsA("ImageLabel") or part.Name == "Lamp" then
			part.Visible = false
		end
	end
end

return MapPaint
