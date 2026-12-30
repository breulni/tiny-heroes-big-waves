-- The picture of one map: a small 3D diorama, or a painted silhouette as long as its meshes do not exist.
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local Scene = require(script.Parent.Scene)

local MapArt = {}

local rgb = Color3.fromRGB
MapArt.COLORS = {
	SunnyVillage = rgb(255, 138, 52),
	FrozenHarbor = rgb(96, 200, 255),
	VolcanoPath = rgb(255, 66, 36),
	ShatteredCrown = rgb(160, 96, 255),
	BlackMire = rgb(104, 226, 110),
	SunTombs = rgb(255, 194, 74),
	AbyssGate = rgb(64, 224, 255),
}

-- { prop, x, z, yaw, scale }
local DIORAMAS = {
	SunnyVillage = {
		{ "House1", -9, 0, 28, 1 },
		{ "House2", 10, 2, -28, 1 },
		{ "Windmill", 2, 16, 10, 1 },
	},
	FrozenHarbor = {
		{ "Lighthouse", 9, 6, 0, 1 },
		{ "Shipwreck", -7, 0, 24, 0.85 },
		{ "IceSpikes", 14, -6, 0, 1 },
	},
	VolcanoPath = { { "Volcano", 0, 0, 0, 1 } },
	ShatteredCrown = { { "Citadel", 0, 0, 0, 1 } },
	BlackMire = { { "SunkenTemple", 0, 0, 0, 1 } },
	SunTombs = { { "Pyramid", 0, 0, 0, 1 } },
	AbyssGate = { { "RiftGate", 0, 0, 0, 1 } },
}

-- Everything below is drawn in a box of 200 x 170 and scaled as a whole.
local BOX = Vector2.new(200, 170)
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

-- The meshes the pictures need.
function MapArt.props(): { string }
	local keys = {}
	for _, pieces in DIORAMAS do
		for _, piece in pieces do
			table.insert(keys, "prop/" .. piece[1])
		end
	end
	return keys
end

-- `size` is the height in pixels. `hidden` keeps only the dark shape.
function MapArt.create(props: Kit.Props, mapId: string, size: number, hidden: boolean?): Frame
	local width = size * BOX.X / BOX.Y
	local p: Kit.Props = {
		Name = "Art",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(width, size),
	}
	for key, value in props do
		p[key] = value
	end
	local frame = Kit.make("Frame", p)
	local view = { yaw = 28, pitch = 18, aspect = width / size, zoom = 1.12 }
	local tint = if hidden then Color3.fromRGB(26, 28, 44) else Kit.colors.white
	if
		DIORAMAS[mapId] and ModelView.diorama({ ImageColor3 = tint, Parent = frame }, DIORAMAS[mapId], view)
	then
		return frame
	end
	local draw = paint[mapId]
	if draw then
		local box = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(BOX.X, BOX.Y),
			Parent = frame,
		}, { Kit.make("UIScale", { Scale = size / BOX.Y }) })
		draw(box, MapArt.COLORS[mapId])
		if hidden then
			for _, part in box:GetDescendants() do
				if part:IsA("UIGradient") then
					part.Color = ColorSequence.new(rgb(26, 28, 44), rgb(14, 15, 24))
				elseif part:IsA("ImageLabel") then
					part.Visible = false
				end
			end
		end
	end
	return frame
end

-- Banks of fog in front of something. Returns the frame and a function that blows the fog away.
function MapArt.fog(props: Kit.Props, zindex: number?): (Frame, () -> ())
	local p: Kit.Props =
		{ Name = "Fog", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = zindex }
	for key, value in props do
		p[key] = value
	end
	local frame = Kit.make("Frame", p)
	local banks = {}
	for i, bank in { { 0.28, 0.6, 1.1, 0.9 }, { 0.72, 0.52, 1.15, 0.95 }, { 0.5, 0.82, 1.5, 0.8 } } do
		local image = Scene.image("smoke", {
			Position = UDim2.fromScale(bank[1], bank[2]),
			Size = UDim2.fromScale(bank[3], bank[4]),
			ImageColor3 = rgb(104, 110, 146),
			ImageTransparency = 0.3,
			Parent = frame,
		})
		Scene.loop(image, 5 + i, { Position = UDim2.fromScale(bank[1] + 0.06, bank[2] - 0.02) }, true)
		table.insert(banks, image)
	end
	return frame,
		function()
			for i, image in banks do
				local side = if i % 2 == 0 then 1 else -1
				Scene.tween(image, 1.5, {
					Position = UDim2.fromScale(0.5 + side * 1.1, 0.3),
					Size = UDim2.fromScale(2, 1.6),
					ImageTransparency = 1,
				}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			end
		end
end

return MapArt
