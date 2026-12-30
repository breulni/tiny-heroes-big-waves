-- The world map: one winding road from the village to the end of the world, wider than the screen. You travel along
-- it, and after a win the road grows to the next place and the fog around it blows away.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Difficulties = require(Shared.config.Difficulties)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Sound = require(script.Parent.Parent.world.Sound)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local MapArt = require(script.Parent.MapArt)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local WorldLand = require(script.Parent.WorldLand)
local WorldRoad = require(script.Parent.WorldRoad)
local WorldScroll = require(script.Parent.WorldScroll)

local WorldMap = {}

WorldMap.ENDLESS = "Endless"

local rgb = Color3.fromRGB
local WIDTH = 3320
-- x in pixels from the village, y as share of the height, size of the picture: every next place is bigger.
-- `to` are the bends of the road to the next place. Order = Maps.ORDER.
type Place = { x: number, y: number, size: number, to: { Vector2 } }
local PLACES: { [string]: Place } = {
	SunnyVillage = {
		x = 230,
		y = 0.79,
		size = 132,
		to = { Vector2.new(400, 0.93), Vector2.new(480, 0.78) },
	},
	FrozenHarbor = {
		x = 610,
		y = 0.55,
		size = 144,
		to = { Vector2.new(790, 0.47), Vector2.new(845, 0.68) },
	},
	VolcanoPath = {
		x = 1000,
		y = 0.8,
		size = 158,
		to = { Vector2.new(1175, 0.94), Vector2.new(1265, 0.76) },
	},
	ShatteredCrown = {
		x = 1420,
		y = 0.6,
		size = 174,
		to = { Vector2.new(1610, 0.49), Vector2.new(1680, 0.7) },
	},
	BlackMire = {
		x = 1870,
		y = 0.8,
		size = 198,
		to = { Vector2.new(2070, 0.94), Vector2.new(2170, 0.76) },
	},
	SunTombs = {
		x = 2370,
		y = 0.65,
		size = 222,
		to = { Vector2.new(2580, 0.54), Vector2.new(2680, 0.76) },
	},
	AbyssGate = { x = 2930, y = 0.76, size = 252, to = {} },
}
local RIFT = { x = 1205, y = 0.4, size = 150 }
local ROAD_START = Vector2.new(-90, 0.98)
local HOPS = 3 -- pieces of road from one place to the next
-- Edge, middle and crown of the road that leaves each place.
local ROADS = {
	{ rgb(18, 15, 21), rgb(86, 72, 68), rgb(112, 95, 84) },
	{ rgb(40, 62, 94), rgb(142, 170, 198), rgb(186, 208, 228) },
	{ rgb(22, 13, 16), rgb(76, 50, 48), rgb(104, 66, 58) },
	{ rgb(20, 15, 35), rgb(84, 72, 120), rgb(112, 98, 152) },
	{ rgb(14, 20, 18), rgb(76, 69, 48), rgb(104, 95, 64) },
	{ rgb(88, 58, 43), rgb(192, 144, 90), rgb(224, 178, 114) },
}
local ARROW = 92
local SIDE = 96 -- a place counts as in view when this much around its middle is

local function pointOf(index: number): number
	return 2 + (index - 1) * HOPS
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
	local dark = color:Lerp(Kit.colors.ink, 0.6)
	local cloth = Scene.gradient({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(36, 48),
		ZIndex = 3,
		Parent = pole,
	}, { color:Lerp(Kit.colors.ink, 0.15), dark })
	Scene.skull(24, Kit.colors.text, { Position = UDim2.fromOffset(6, 9), Parent = cloth })
	for side = 0, 1 do
		local tail = Scene.slope(pole, UDim2.fromOffset(4 + side * 18, 52), 18, 14, side == 1, dark, dark)
		tail.Rotation = 180
	end
end

local function plate(body: Frame, name: string, art: number, color: Color3): UIStroke
	local ribbon = Scene.gradient({
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, art + 2),
		Size = UDim2.fromOffset(if #name > 19 then 250 else 212, 38),
		ZIndex = 5,
		Parent = body,
	}, { Kit.colors.paperDark, Kit.colors.ink })
	Kit.corner(4).Parent = ribbon
	local stroke = Kit.stroke(color, 2)
	stroke.Parent = ribbon
	ScreenUtil.line({
		Text = name,
		TextSize = 25,
		Position = UDim2.fromOffset(8, 2),
		Size = UDim2.new(1, -16, 1, -4),
		Parent = ribbon,
	})
	return stroke
end

local function light(body: Frame, art: number, color: Color3, strength: number): ImageLabel
	return Scene.image("glow", {
		Position = UDim2.new(0.5, 0, 0, art * 0.78),
		Size = UDim2.fromOffset(art * 3, art * 1.75),
		ImageColor3 = color,
		ImageTransparency = 1 - strength,
		ZIndex = 0,
		Parent = body,
	})
end

-- One place on the road. Returns the edge of its name plate, which turns gold when it is selected.
local function drawPlace(body: Frame, mapId: string, wins, need: string?, current: boolean): UIStroke
	local won = wins and wins[mapId] or {}
	local color = MapArt.COLORS[mapId]
	local art = PLACES[mapId].size
	local half = art * MapArt.ASPECT / 2
	local picture = { Position = UDim2.new(0.5, 0, 0, art + 6), ZIndex = 2, Parent = body }

	if need then
		light(body, art, rgb(70, 76, 110), 0.3)
		MapArt.create(picture, mapId, art, true)
		MapArt.fog({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(half * 2 + 20, art),
			Parent = body,
		}, 3)
		Icons.create("lock", 46, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, art * 0.55),
			ZIndex = 4,
			Parent = body,
		}, rgb(190, 192, 210))
	else
		local ground = light(body, art, color, if current then 0.75 else 0.42)
		MapArt.create(picture, mapId, art)
		if current then
			Scene.loop(ground, 1.1, {
				ImageTransparency = 0.5,
				Size = UDim2.fromOffset(art * 3.3, art * 2.05),
			}, true)
			for i, side in { -1, 1 } do
				local x = side * (half - 10)
				local fire = Scene.image("fire", {
					Position = UDim2.new(0.5, x, 0, art - 12),
					Size = UDim2.fromOffset(46, 64),
					ImageTransparency = 0.05,
					ZIndex = 4,
					Parent = body,
				})
				Scene.loop(fire, 0.32 + i * 0.07, {
					Size = UDim2.fromOffset(58, 86),
					Position = UDim2.new(0.5, x, 0, art - 24),
					ImageTransparency = 0.3,
				}, true)
			end
			Scene.embers(body, 7, Kit.colors.gold, 4)
		end
		if next(won) then
			banner(body, color)
		end
	end

	local stroke = plate(body, Maps.defs[mapId].name, art, Kit.colors.gray)
	if need then
		ScreenUtil.line({
			Text = need,
			TextSize = 20,
			TextColor3 = Kit.colors.muted,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, art + 42),
			Size = UDim2.fromOffset(268, 26),
			ZIndex = 5,
			Parent = body,
		})
	else
		for i, difficultyId in Difficulties.ORDER do
			local earned = won[difficultyId] == true
			Scene.skull(26, if earned then Difficulties.defs[difficultyId].color else rgb(66, 68, 86), {
				Position = UDim2.new(0.5, -49 + (i - 1) * 36, 0, art + 44),
				ZIndex = 5,
				Parent = body,
			})
		end
	end
	return stroke
end

local function drawRift(body: Frame, unlocked: boolean): UIStroke
	local color = if unlocked then Kit.colors.purple else rgb(74, 74, 98)
	local y = RIFT.size - 46
	light(body, RIFT.size, color, 0.6)
	for i = 1, 2 do
		local ring = Scene.image("ring", {
			Position = UDim2.new(0.5, 0, 0, y),
			Size = UDim2.fromOffset(150 + i * 26, 150 + i * 26),
			ImageColor3 = color:Lerp(Kit.colors.crystal, 0.3 * i),
			ImageTransparency = if unlocked then 0.1 else 0.5,
			ZIndex = 2,
			Parent = body,
		})
		Scene.loop(ring, 1.6 + i * 0.5, { Size = UDim2.fromOffset(190 + i * 30, 130) }, true)
	end
	Icons.create(if unlocked then "endless" else "lock", 46, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y),
		ZIndex = 4,
		Parent = body,
	}, if unlocked then Kit.colors.white else rgb(190, 192, 210))
	return plate(body, "Endless", RIFT.size, Kit.colors.gray)
end

-- "There is more this way": darkness at the edge with a chevron that you can tap to travel one place.
local function edge(root: Frame, panelWidth: number, side: number, onTap: () -> ())
	local isLeft = side < 0
	local anchor = Vector2.new(if isLeft then 0 else 1, 0)
	local shade = Scene.gradient({
		Name = "Edge",
		AnchorPoint = anchor,
		Position = if isLeft then UDim2.fromOffset(-250, -150) else UDim2.new(1, -panelWidth, 0, -150),
		Size = UDim2.new(0, if isLeft then 370 else 120, 1, 300),
		Visible = false,
		Parent = root,
	}, { Kit.colors.ink }, if isLeft then { 0, 0.1, 0.3, 1 } else { 1, 0.3 }, 0)
	local button = Kit.make("TextButton", {
		Name = if isLeft then "Back" else "Onward",
		Text = "",
		BackgroundTransparency = 1,
		Selectable = false, -- a gamepad walks from place to place
		AnchorPoint = Vector2.new(anchor.X, 0.5),
		Position = UDim2.new(anchor.X, if isLeft then 4 else -panelWidth - 4, 0.47, 0),
		Size = UDim2.fromOffset(ARROW, 132),
		Visible = false,
		Parent = root,
	})
	local holder = ScreenUtil.box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(60, 60),
		Parent = button,
	})
	local bars = {}
	for step = 0, 1 do
		for half = -1, 1, 2 do
			table.insert(
				bars,
				Kit.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, side * (step * 16 - 6), 0.5, half * 9),
					Size = UDim2.fromOffset(28, 6),
					Rotation = 45 * half * -side,
					BackgroundColor3 = Kit.colors.edge,
					BackgroundTransparency = if step == 0 then 0.5 else 0,
					Parent = holder,
				}, { Kit.corner(3), Kit.stroke(Kit.colors.ink, 2) })
			)
		end
	end
	Scene.loop(holder, 0.7, { Position = UDim2.new(0.5, side * 9, 0.5, 0) }, true)
	button.Activated:Connect(function()
		Sound.play("click")
		onTap()
	end)
	local shown, lit
	return function(visible: boolean, isGoal: boolean)
		if visible ~= shown then
			shown = visible
			shade.Visible, button.Visible = visible, visible
		end
		if isGoal ~= lit then
			lit = isGoal
			for _, bar in bars do
				bar.BackgroundColor3 = if isGoal then Kit.colors.gold else Kit.colors.text
			end
		end
	end
end

-- Draws in `root` beside a panel of `panelWidth`. Returns { open(), render(profile, selected) }: call open when the
-- screen appears, render after every change.
function WorldMap.create(root: Frame, bleed: GuiObject, panelWidth: number, onSelect: (string) -> ())
	local gui = root:FindFirstAncestorOfClass("ScreenGui") :: ScreenGui
	local scroll = WorldScroll.create(root, WIDTH, panelWidth)
	local canvas = scroll.canvas
	local function level(name: string, zindex: number): Frame
		return ScreenUtil.box({
			Name = name,
			Size = UDim2.new(0, WIDTH, 1, 0),
			ZIndex = zindex,
			Parent = canvas,
		})
	end

	local points, spots = { ROAD_START }, {}
	for _, mapId in Maps.ORDER do
		local place = PLACES[mapId]
		table.insert(spots, Vector2.new(place.x, place.y))
		table.insert(points, Vector2.new(place.x, place.y))
		for _, bend in place.to do
			table.insert(points, bend)
		end
	end
	local road = WorldRoad.new(points, WIDTH)
	WorldLand.draw(level("Land", 1), scroll, { width = WIDTH, places = spots, road = road }, bleed)
	local roads = level("Road", 2)
	for layer, width in { 32, 22, 11 } do
		for i, colors in ROADS do
			local from = if i == 1 then 1 else pointOf(i)
			WorldRoad.draw(
				{ Color3 = colors[layer], Thickness = width, ZIndex = layer, Parent = roads },
				road,
				from,
				pointOf(i + 1)
			)
		end
	end
	-- Everything past the last open place lies in the dark.
	local veil = Scene.gradient({
		Name = "Veil",
		Position = UDim2.fromOffset(0, -150),
		Size = UDim2.new(0, WIDTH + 900, 1, 300),
		ZIndex = 3,
		Parent = canvas,
	}, { rgb(9, 10, 18) }, { 1, 0.62, 0.52, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45 }, 0)
	local trails = level("Trail", 4)
	local spark = Scene.image("glow", {
		Name = "Spark",
		Size = UDim2.fromOffset(170, 170),
		ImageColor3 = Kit.colors.gold,
		Visible = false,
		ZIndex = 20,
		Parent = canvas,
	})

	local map = {}
	local wins, picked
	local reached = 1 -- the last place that is drawn as open
	local seen: number? -- the last place the player has seen opening
	local isOpening = false
	local destination = 0 -- the last open place according to the wins; `reached` follows it during a journey
	local journey = 0 -- counts, so an old journey notices that it is over
	local nodes: { [string]: { holder: Frame, body: Frame?, stroke: UIStroke?, state: string? } } = {}

	-- Two strokes per part: a soft shine and the gold itself.
	local function trail(name: string): (number, number) -> ()
		local strokes = {}
		for i, width in { 10, 4 } do
			strokes[i] = Kit.make("Path2D", {
				Name = name,
				Color3 = if i == 1 then rgb(120, 74, 28) else Kit.colors.gold, -- a Path2D cannot be see-through
				Thickness = width,
				Visible = false,
				Parent = trails,
			})
		end
		return function(from, to)
			for _, stroke in strokes do
				stroke.Visible = to > from
				if to > from then
					WorldRoad.shape(stroke, road, from, to)
				end
			end
		end
	end
	local setWalked, setGrowing = trail("Walked"), trail("Growing")

	local function setVeil(t: number)
		local last = pointOf(#Maps.ORDER)
		-- After the last place the dark slides away for good.
		local x = WorldRoad.at(road, t).X + 130 + math.max(0, t - last + HOPS) / HOPS * 700
		veil.Position = UDim2.fromOffset(x, -150)
	end

	local function addNode(id: string, place)
		local holder = ScreenUtil.box({
			Name = id,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0, place.x, place.y, 14 - place.size),
			Size = UDim2.fromOffset(math.max(212, place.size * MapArt.ASPECT), place.size + 74),
			-- A banner never covers the name of the place above it.
			ZIndex = 15 - math.floor(place.y * 10),
			Parent = canvas,
		})
		-- Not culled like the scenery: seven places are cheap, and their 3D pictures keep loading while out of view.
		local hit = scroll.tap({ Parent = holder }, function()
			scroll.go(place.x, 0.5)
			onSelect(id)
		end)
		hit.SelectionGained:Connect(function()
			scroll.go(place.x, 0.35)
		end)
		nodes[id] = { holder = holder }
		return nodes[id]
	end

	-- Only touches a place when its own state changed. Returns its new body, or nil.
	local function redraw(id: string, state: string, draw: (Frame) -> UIStroke): Frame?
		local node = nodes[id]
		if node.state == state then
			return nil
		end
		node.state = state
		if node.body then
			node.body:Destroy()
		end
		local body = ScreenUtil.box({ Name = "Body", Size = UDim2.fromScale(1, 1), Parent = node.holder })
		node.body = body
		node.stroke = draw(body)
		return body
	end

	local function mark()
		for id, node in nodes do
			local stroke = node.stroke
			if stroke then
				stroke.Color = if id == picked then Kit.colors.gold else Kit.colors.gray
				stroke.Thickness = if id == picked then 4 else 2
			end
		end
	end

	local function drawNodes(): { [string]: Frame? }
		local fresh = {}
		for i, mapId in Maps.ORDER do
			local need = if i <= reached
				then nil
				else Progress.requirement(wins, mapId, Difficulties.ORDER[1]) or Progress.requirement(
					nil,
					mapId,
					Difficulties.ORDER[1]
				)
			local isCurrent = i == reached
			local state = `{need or "open"}/{isCurrent}`
			for _, difficultyId in Difficulties.ORDER do
				local won = wins and wins[mapId]
				state ..= if won and won[difficultyId] then "1" else "0"
			end
			fresh[mapId] = redraw(mapId, state, function(body)
				return drawPlace(body, mapId, wins, need, isCurrent)
			end)
		end
		mark()
		return fresh
	end

	local setBack, setOnward
	local function hints()
		local left, wide = scroll.left(), scroll.view()
		local goal = spots[reached].X
		setBack(spots[1].X - SIDE < left, goal < left)
		setOnward(spots[#spots].X + SIDE > left + wide, goal > left + wide)
	end

	local function travel(side: number)
		local centre, best = scroll.centre(), nil
		for i = 1, #spots do
			local x = spots[if side > 0 then i else #spots + 1 - i].X
			best = x
			if (x - centre) * side > 40 then
				break
			end
		end
		scroll.go(best, 0.55)
	end
	setBack = edge(root, panelWidth, -1, function()
		travel(-1)
	end)
	setOnward = edge(root, panelWidth, 1, function()
		travel(1)
	end)
	scroll.onMove(hints)

	local function settle(index: number)
		reached, seen, destination = index, index, index
		local t = pointOf(index)
		setWalked(1, t)
		setGrowing(0, 0)
		setVeil(t)
		spark.Visible = false
		drawNodes()
		hints()
	end

	-- The fog in front of a place that just opened, blown away by a flash of its own colour.
	local function unveil(mapId: string, body: Frame)
		local art = PLACES[mapId].size
		local fog, lift = MapArt.fog({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(art * MapArt.ASPECT + 40, art + 10),
			Parent = body,
		}, 6)
		lift()
		task.delay(1.6, fog.Destroy, fog)
		local flash = light(body, art, MapArt.COLORS[mapId]:Lerp(Kit.colors.white, 0.5), 1)
		flash.ZIndex = 7
		Scene.tween(flash, 1.1, { ImageTransparency = 1, Size = UDim2.fromOffset(art * 5, art * 4) })
		task.delay(1.2, flash.Destroy, flash)
		Sound.play("reward")
	end

	-- Travels from the last place the player knew to the new one: the road first, then the light.
	local function reveal(to: number)
		journey += 1
		destination = to
		local turn = journey
		local from = reached
		scroll.touched = false
		scroll.go(spots[from].X)
		if GuiService.ReducedMotionEnabled then
			settle(to)
			scroll.go(spots[to].X)
			return
		end
		task.spawn(function()
			task.wait(0.55)
			local start, finish = pointOf(from), pointOf(to)
			local time = math.min(1.1 + (to - from) * 0.6, 4)
			local began = os.clock()
			setWalked(1, start)
			while turn == journey and gui.Enabled do
				local share = math.min((os.clock() - began) / time, 1)
				local t = start + (finish - start) * share * share * (3 - 2 * share)
				local tip = WorldRoad.at(road, t)
				setGrowing(start, t)
				setVeil(t)
				spark.Visible = true
				spark.Position = UDim2.new(0, tip.X, tip.Y, 0)
				if not scroll.touched then
					scroll.go(tip.X)
				end
				while reached < to and t >= pointOf(reached + 1) - 0.05 do
					reached += 1
					local mapId = Maps.ORDER[reached]
					local body = drawNodes()[mapId]
					if body then
						unveil(mapId, body)
					end
				end
				if share == 1 then
					break
				end
				RunService.PreRender:Wait()
			end
			if turn == journey then
				settle(to)
			end
		end)
	end

	function map.open()
		isOpening = true
	end

	function map.render(profile, selected: string)
		wins, picked = profile and profile.wins, selected
		local furthest = table.find(Maps.ORDER, Progress.furthestMap(wins)) :: number
		seen = seen or furthest
		-- The rift only appears once the first run is over; before that it is one more thing to wonder about.
		if profile and profile.stats and (profile.stats.runs or 0) > 0 then
			if not nodes[WorldMap.ENDLESS] then
				addNode(WorldMap.ENDLESS, RIFT)
			end
			local unlocked = Progress.isEndlessUnlocked(wins)
			redraw(WorldMap.ENDLESS, tostring(unlocked), function(body)
				return drawRift(body, unlocked)
			end)
		end

		local first = isOpening
		isOpening = false
		if first or furthest ~= destination then
			journey += 1
			settle(math.min(seen :: number, furthest))
			local isRift = selected == WorldMap.ENDLESS and nodes[selected] ~= nil
			scroll.go(if isRift then RIFT.x else (PLACES[selected] or PLACES[Maps.ORDER[reached]]).x)
			if first and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject =
					nodes[if isRift then selected else Maps.ORDER[reached]].holder:FindFirstChild("Hit") :: any
			end
			if furthest > reached then
				reveal(furthest)
			end
		else
			drawNodes()
		end
	end

	for _, mapId in Maps.ORDER do
		addNode(mapId, PLACES[mapId])
	end
	-- What was open before this session is no news; neither is a place where the player already fought.
	Store.observe("profile", function(profile)
		if profile and not seen then
			seen = table.find(Maps.ORDER, Progress.furthestMap(profile.wins))
		end
	end)
	Store.observe("run", function(run)
		local index = run and table.find(Maps.ORDER, run.mapId)
		if index and seen and index > seen then
			seen = index
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonL1 then
			travel(-1)
		elseif gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonR1 then
			travel(1)
		end
	end)
	return map
end

return WorldMap
