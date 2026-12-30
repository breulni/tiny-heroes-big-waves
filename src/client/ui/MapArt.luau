-- The picture of one map: a small 3D diorama, or a painting as long as its meshes do not exist.
local Models = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Models)
local Kit = require(script.Parent.Kit)
local MapPaint = require(script.Parent.MapPaint)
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
MapArt.ASPECT = MapPaint.BOX.X / MapPaint.BOX.Y

-- { prop, x, z, yaw, scale }. The first one makes the picture, the others join as soon as their mesh exists.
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
	BlackMire = {
		{ "SunkenTemple", 2, 6, 0, 0.9 },
		{ "WitchHut", -15, -9, 24, 0.95 },
		{ "SwampTree", 18, -4, 0, 0.9 },
		{ "Mushrooms", 7, -14, 0, 0.8 },
	},
	SunTombs = {
		{ "Pyramid", 2, 14, 0, 0.8 },
		{ "SunColossus", -15, -12, 16, 0.8 },
		{ "Obelisk", 17, -10, 0, 0.9 },
		{ "DeadPalm", 9, -17, 0, 0.7 },
	},
	AbyssGate = {
		{ "RiftGate", 0, 0, 0, 1 },
		{ "VoidSpire", -18, 9, 0, 0.8 },
		{ "VoidSpire", 19, 7, 140, 0.95 },
		{ "VoidCrystals", -12, -9, 0, 0.8 },
		{ "GuardianStatue", 14, -10, -20, 0.55 },
	},
}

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

-- What can be shown of a diorama now, nil when its main mesh is missing.
local function available(mapId: string)
	local pieces = {}
	for i, piece in DIORAMAS[mapId] or {} do
		if Models.has("prop/" .. piece[1]) then
			table.insert(pieces, piece)
		elseif i == 1 then
			return nil
		end
	end
	return if #pieces > 0 then pieces else nil
end

-- `size` is the height in pixels. `hidden` keeps only the dark shape.
function MapArt.create(props: Kit.Props, mapId: string, size: number, hidden: boolean?): Frame
	local width = size * MapArt.ASPECT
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
	local pieces = available(mapId)
	if not pieces then
		MapPaint.draw(frame, mapId, MapArt.COLORS[mapId], size, hidden)
		return frame
	end
	if mapId == "AbyssGate" and not hidden then
		-- The gate mesh is an empty ring; the light of the other side shines through it.
		for i = 1, 2 do
			Scene.image("glow", {
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1.3 - i * 0.35, 1.6 - i * 0.4),
				ImageColor3 = MapArt.COLORS[mapId]:Lerp(Kit.colors.white, i * 0.25 - 0.25),
				ImageTransparency = 0.1,
				ZIndex = 0,
				Parent = frame,
			})
		end
	end
	local tint = if hidden then Color3.fromRGB(26, 28, 44) else Kit.colors.white
	local view = { yaw = 28, pitch = 18, aspect = MapArt.ASPECT, zoom = 1.12 }
	ModelView.diorama({ ImageColor3 = tint, Parent = frame }, pieces, view)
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
