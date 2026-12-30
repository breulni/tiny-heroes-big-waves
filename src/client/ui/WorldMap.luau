-- The world map: a night landscape with one winding road and the maps as places along it.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Difficulties = require(Shared.config.Difficulties)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local MapArt = require(script.Parent.MapArt)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local WorldMap = {}

WorldMap.ENDLESS = "Endless"

local rgb = Color3.fromRGB
local HORIZON = 0.31
-- Where each place stands, as share of the map. Order = Maps.ORDER.
local PLACES = {
	SunnyVillage = Vector2.new(0.14, 0.73),
	FrozenHarbor = Vector2.new(0.38, 0.5),
	VolcanoPath = Vector2.new(0.62, 0.8),
	ShatteredCrown = Vector2.new(0.85, 0.5),
}
local RIFT = Vector2.new(0.61, 0.25)
local ROAD_START = Vector2.new(-0.06, 0.96)
local ART = 150

local function drawLand(root: Frame, bleed: GuiObject)
	Scene.gradient({ Name = "Sky", Parent = bleed }, {
		rgb(8, 9, 22),
		rgb(20, 20, 48),
		rgb(78, 44, 74),
		rgb(150, 74, 58),
		rgb(20, 18, 30),
	})
	local land = ScreenUtil.box({ Name = "Land", Size = UDim2.fromScale(1, 1), Parent = root })
	Scene.image("glow", {
		Position = UDim2.fromScale(0.3, 0.1),
		Size = UDim2.fromOffset(460, 460),
		ImageColor3 = rgb(150, 170, 230),
		ImageTransparency = 0.45,
		Parent = land,
	})
	Kit.make("Frame", {
		Name = "Moon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.3, 0.1),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = rgb(226, 230, 246),
		Parent = land,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	Scene.image("smoke", {
		Position = UDim2.fromScale(0.32, 0.135),
		Size = UDim2.fromOffset(330, 60),
		ImageColor3 = rgb(44, 40, 70),
		ImageTransparency = 0.15,
		Parent = land,
	})

	local far = { rgb(86, 74, 116), rgb(52, 46, 84), rgb(70, 52, 84) }
	for _, peak in
		{
			{ 0.02, 210, 110 },
			{ 0.17, 260, 150 },
			{ 0.33, 220, 104 },
			{ 0.48, 300, 164 },
			{ 0.66, 240, 118 },
			{ 0.8, 300, 170 },
			{ 0.97, 280, 130 },
		}
	do
		Scene.peak(land, peak[1], HORIZON + 0.02, peak[2], peak[3], far[1], far[2], far[3])
	end
	local near = { rgb(52, 48, 76), rgb(27, 26, 46), rgb(20, 20, 34) }
	for _, peak in
		{
			{ 0.08, 230, 86 },
			{ 0.26, 270, 74 },
			{ 0.42, 220, 82 },
			{ 0.57, 260, 70 },
			{ 0.74, 250, 92 },
			{ 0.92, 260, 80 },
		}
	do
		Scene.peak(land, peak[1], HORIZON + 0.05, peak[2], peak[3], near[1], near[2], near[3])
	end
	Scene.gradient({
		Name = "Ground",
		Position = UDim2.new(0, -250, HORIZON + 0.045, 0),
		Size = UDim2.new(1, 500, 1 - HORIZON, 150),
		Parent = land,
	}, { rgb(20, 20, 34), rgb(32, 30, 44), rgb(24, 22, 32), rgb(12, 12, 18) })
	for i, x in { 0.1, 0.5, 0.86 } do
		local haze = Scene.image("smoke", {
			Position = UDim2.fromScale(x, HORIZON + 0.05),
			Size = UDim2.fromOffset(760, 120),
			ImageColor3 = rgb(96, 82, 128),
			ImageTransparency = 0.62,
			Parent = land,
		})
		Scene.loop(haze, 9 + i * 2, { Position = UDim2.fromScale(x + 0.05, HORIZON + 0.045) }, true)
	end
	return land
end

local function pine(parent, x: number, y: number, size: number)
	local light, dark = rgb(38, 48, 58), rgb(18, 24, 34)
	for tier = 0, 2 do
		local width, height = size * (0.38 + tier * 0.16), size * 0.46
		local top = -size + tier * size * 0.27
		Scene.slope(parent, UDim2.new(x, -width / 2, y, top), width / 2, height, true, light, dark)
		Scene.slope(parent, UDim2.new(x, 0, y, top), width / 2, height, false, dark, dark)
	end
end

-- A smooth line through the places. Path2D wants the tangents relative to each point.
local function road(parent, points: { Vector2 }, color: Color3, thickness: number): Path2D
	local controls = {}
	for i, point in points do
		local before, after = points[i - 1] or point, points[i + 1] or point
		local tangent = (after - before) * 0.22
		-- Flat on arrival, so the road bends like a road and not like a wire.
		tangent = Vector2.new(tangent.X, tangent.Y * 0.35)
		table.insert(
			controls,
			Path2DControlPoint.new(
				UDim2.fromScale(point.X, point.Y),
				UDim2.fromScale(-tangent.X, -tangent.Y),
				UDim2.fromScale(tangent.X, tangent.Y)
			)
		)
	end
	local path = Kit.make("Path2D", { Color3 = color, Thickness = thickness, Parent = parent })
	path:SetControlPoints(controls)
	return path
end

local function banner(parent: Instance, color: Color3)
	local pole = Kit.make("Frame", {
		Name = "Banner",
		Position = UDim2.fromOffset(6, -14),
		Size = UDim2.fromOffset(4, 92),
		BackgroundColor3 = Kit.colors.edge,
		ZIndex = 3,
		Parent = parent,
	})
	local cloth = Scene.gradient({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(36, 48),
		ZIndex = 3,
		Parent = pole,
	}, { color:Lerp(Kit.colors.ink, 0.15), color:Lerp(Kit.colors.ink, 0.6) })
	Scene.skull(24, Kit.colors.text, { Position = UDim2.fromOffset(6, 9), Parent = cloth })
	for side = 0, 1 do
		Scene.slope(
			pole,
			UDim2.fromOffset(4 + side * 18, 52),
			18,
			14,
			side == 1,
			color:Lerp(Kit.colors.ink, 0.6),
			color:Lerp(Kit.colors.ink, 0.6)
		).Rotation =
			180
	end
end

local function plate(node: Frame, name: string, color: Color3): UIStroke
	local ribbon = Scene.gradient({
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, ART + 2),
		Size = UDim2.fromOffset(212, 38),
		ZIndex = 5,
		Parent = node,
	}, { Kit.colors.paperDark, Kit.colors.ink })
	Kit.corner(4).Parent = ribbon
	local stroke = Kit.stroke(color, 2)
	stroke.Parent = ribbon
	ScreenUtil.line({
		Text = name,
		TextSize = 25,
		TextWrapped = false,
		Position = UDim2.fromOffset(8, 2),
		Size = UDim2.new(1, -16, 1, -4),
		Parent = ribbon,
	})
	return stroke
end

local function holder(canvas: Frame, name: string, at: Vector2): Frame
	return ScreenUtil.box({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(at.X, 0, at.Y, -ART + 14),
		Size = UDim2.fromOffset(212, ART + 74),
		ZIndex = 2,
		Parent = canvas,
	})
end

local function light(node: Frame, color: Color3, strength: number, tall: number?): ImageLabel
	return Scene.image("glow", {
		Position = UDim2.fromOffset(106, ART - 34),
		Size = UDim2.fromOffset(470, tall or 270),
		ImageColor3 = color,
		ImageTransparency = 1 - strength,
		ZIndex = 0,
		Parent = node,
	})
end

-- One place on the road. Returns the edge of its name plate, which turns gold when it is selected.
local function drawPlace(node: Frame, mapId: string, wins, current: boolean): UIStroke
	local need = Progress.requirement(wins, mapId, Difficulties.ORDER[1])
	local won = wins and wins[mapId] or {}
	local color = MapArt.COLORS[mapId]
	local art = { Position = UDim2.fromOffset(106, ART + 6), ZIndex = 2, Parent = node }

	if need then
		light(node, rgb(70, 76, 110), 0.3)
		MapArt.create(art, mapId, ART, true)
		MapArt.fog({ Size = UDim2.fromOffset(212, ART), Parent = node }, 3)
		Icons.create("lock", 44, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(106, ART * 0.52),
			ZIndex = 4,
			Parent = node,
		}, rgb(190, 192, 210))
	else
		local ground = light(node, color, if current then 0.75 else 0.42)
		MapArt.create(art, mapId, ART)
		if current then
			Scene.loop(ground, 1.1, { ImageTransparency = 0.5, Size = UDim2.fromOffset(520, 320) }, true)
			for i, x in { 26, 186 } do
				local fire = Scene.image("fire", {
					Position = UDim2.fromOffset(x, ART - 12),
					Size = UDim2.fromOffset(46, 64),
					ImageTransparency = 0.05,
					ZIndex = 4,
					Parent = node,
				})
				Scene.loop(fire, 0.32 + i * 0.07, {
					Size = UDim2.fromOffset(58, 86),
					Position = UDim2.fromOffset(x, ART - 24),
					ImageTransparency = 0.3,
				}, true)
			end
			Scene.embers(node, 7, Kit.colors.gold, 4)
		end
		if next(won) then
			banner(node, color)
		end
	end

	local stroke = plate(node, Maps.defs[mapId].name, Kit.colors.gray)
	if need then
		ScreenUtil.line({
			Text = need,
			TextSize = 20,
			TextColor3 = Kit.colors.muted,
			TextWrapped = false,
			Position = UDim2.fromOffset(-20, ART + 42),
			Size = UDim2.fromOffset(252, 26),
			ZIndex = 5,
			Parent = node,
		})
	else
		for i, difficultyId in Difficulties.ORDER do
			local earned = won[difficultyId] == true
			Scene.skull(26, if earned then Difficulties.defs[difficultyId].color else rgb(66, 68, 86), {
				Position = UDim2.fromOffset(106 - 49 + (i - 1) * 36, ART + 44),
				ZIndex = 5,
				Parent = node,
			})
		end
	end
	return stroke
end

local function drawRift(node: Frame, unlocked: boolean): UIStroke
	local color = if unlocked then Kit.colors.purple else rgb(74, 74, 98)
	light(node, color, 0.6)
	for i = 1, 2 do
		local ring = Scene.image("ring", {
			Position = UDim2.fromOffset(106, ART - 46),
			Size = UDim2.fromOffset(150 + i * 26, 150 + i * 26),
			ImageColor3 = color:Lerp(Kit.colors.crystal, 0.3 * i),
			ImageTransparency = if unlocked then 0.1 else 0.5,
			ZIndex = 2,
			Parent = node,
		})
		Scene.loop(ring, 1.6 + i * 0.5, { Size = UDim2.fromOffset(190 + i * 30, 130) }, true)
	end
	Icons.create(if unlocked then "endless" else "lock", 46, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(106, ART - 46),
		ZIndex = 4,
		Parent = node,
	}, if unlocked then Kit.colors.white else rgb(190, 192, 210))
	return plate(node, "Endless", Kit.colors.gray)
end

-- Draws in `root` beside a panel of `panelWidth`. Returns { render(profile, selected) }.
function WorldMap.create(root: Frame, bleed: GuiObject, panelWidth: number, onSelect: (string) -> ())
	drawLand(root, bleed)
	local canvas = ScreenUtil.box({
		Name = "Map",
		Size = UDim2.new(1, -panelWidth, 1, 0),
		Parent = root,
	})
	local random = Random.new(11)
	for _ = 1, 20 do
		local x, y = random:NextNumber(0, 1), random:NextNumber(HORIZON + 0.1, 0.98)
		local free = true
		for _, at in PLACES do
			if math.abs(at.X - x) < 0.15 and y > at.Y - 0.2 and y < at.Y + 0.16 then
				free = false
			end
		end
		if free then
			pine(canvas, x, y, 34 + y * 44)
		end
	end
	local points = { ROAD_START }
	for _, mapId in Maps.ORDER do
		table.insert(points, PLACES[mapId])
	end
	road(canvas, points, rgb(16, 14, 20), 30)
	road(canvas, points, rgb(84, 70, 66), 20)
	road(canvas, points, rgb(104, 88, 78), 10)

	local map = {}
	local shown, trail
	local nodes, strokes = {}, {}

	local function rebuild(profile, endless: boolean)
		for _, node in nodes do
			node:Destroy()
		end
		table.clear(nodes)
		table.clear(strokes)
		if trail then
			trail:Destroy()
		end
		local wins = profile and profile.wins
		local current = Progress.furthestMap(wins)
		trail = road(
			canvas,
			table.move(points, 1, table.find(Maps.ORDER, current) + 1, 1, {}),
			Kit.colors.gold,
			4
		)
		local function add(id: string, at: Vector2)
			local node = holder(canvas, id, at)
			nodes[id] = node
			ScreenUtil.tap(node, function()
				onSelect(id)
			end)
			return node
		end
		for _, mapId in Maps.ORDER do
			strokes[mapId] = drawPlace(add(mapId, PLACES[mapId]), mapId, wins, mapId == current)
		end
		if endless then
			strokes[WorldMap.ENDLESS] =
				drawRift(add(WorldMap.ENDLESS, RIFT), Progress.isEndlessUnlocked(wins))
		end
	end

	function map.render(profile, selected: string)
		-- The rift only appears once the first run is over; before that it is one more thing to wonder about.
		local endless = profile ~= nil and profile.stats ~= nil and (profile.stats.runs or 0) > 0
		local signature = tostring(endless)
		for _, mapId in Maps.ORDER do
			for _, difficultyId in Difficulties.ORDER do
				local won = profile and profile.wins and profile.wins[mapId]
				signature ..= if won and won[difficultyId] then "1" else "0"
			end
		end
		if signature ~= shown then
			shown = signature
			rebuild(profile, endless)
		end
		for id, stroke in strokes do
			local isSelected = id == selected
			stroke.Color = if isSelected then Kit.colors.gold else Kit.colors.gray
			stroke.Thickness = if isSelected then 4 else 2
		end
	end

	return map
end

return WorldMap
