-- One round button per kind of hero on the map, above the hero bar: fires the special that is ready first.
-- The ring fills while it recharges. While you are a hero yourself they make room for the battle buttons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local HeroStats = require(Shared.HeroStats)
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local HeroIcon = require(script.Parent.HeroIcon)
local Icons = require(script.Parent.Icons)
local Toast = require(script.Parent.Toast)
local TowerPanel = require(script.Parent.TowerPanel)

local Specials = {}

local SIZE = 88 -- 44 real pixels and a little more on a small phone
local GAP, PAD = 6, 3
local BOTTOM = 98 -- above the cards of HeroBar
local ARROW = 26
local FACE = { view = { yaw = 18, pitch = 6, zoom = 1.7, rise = -0.18 }, bright = true }
local WAITING = Color3.fromRGB(110, 170, 220)

local row, screen, before, after
local content = 0 -- width of all buttons together
local entries = {}
local entryKey

-- A round portrait with ring and countdown. Also used for the hero you became.
-- tick(seconds left, total seconds) keeps it up to date.
function Specials.button(props: Kit.Props, heroId: string, level: number, skin: string?, onClick: () -> ())
	props.Color = Kit.colors.paperDark
	local button = HudKit.round(props, onClick)
	local portrait = HeroIcon.create({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
		Parent = button,
	}, heroId, level, skin, FACE)
	local model = portrait:FindFirstChildOfClass("ViewportFrame")
	if model then
		Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = model })
	end
	portrait:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	local shade = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.7,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = portrait,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local _, setRing, setColor = HudKit.ring(button, WAITING, 3)
	local number = Kit.title({
		Text = "",
		TextSize = 32,
		-- low in the circle: the face above it stays recognisable
		Position = UDim2.fromScale(0, 0.55),
		Size = UDim2.fromScale(1, 0.45),
		ZIndex = 4,
		Parent = button,
	})
	local rim = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	local metal = rim:FindFirstChildOfClass("UIGradient") :: UIGradient
	local glow = Kit.glow(button, Kit.colors.gold, UDim2.fromScale(1.5, 1.5), -1)
	Kit.pulse(glow, 1.12)
	local wasReady: boolean?
	return button,
		function(left: number, total: number)
			local ready = left <= 0
			setRing(if ready then 1 else 1 - left / math.max(total, 0.1))
			local text = if ready then "" else tostring(math.ceil(left))
			if number.Text ~= text then
				number.Text = text
			end
			if ready ~= wasReady then
				shade.Visible, glow.Visible = not ready, ready
				setColor(if ready then Kit.colors.gold else WAITING)
				rim.Color = if ready then Kit.colors.gold else Kit.colors.edge
				rim.Thickness = if ready then 5 else 2
				metal.Enabled = not ready
				if ready and wasReady ~= nil then
					Kit.bump(portrait, 1.25)
				end
				wasReady = ready
			end
		end
end

-- Keyboard: fires the first special that is ready and has a target in range.
local firing = false
function Specials.fireFirst()
	if firing then
		return
	end
	firing = true
	local problem
	for _, entry in table.clone(entries) do
		if HudKit.left(entry.readyAt) <= 0 then
			local ok, message = Api.request("special", { towerId = entry.towerId })
			problem = if ok then nil else message
			if ok then
				break
			end
		end
	end
	firing = false
	if problem then
		Toast.show(tostring(problem), Kit.colors.red)
	end
end

local function groupsOf(run)
	local groups = {}
	for towerId, tower in run.towers do
		if not Heroes.get(tower.heroId) or not TowerPanel.canControl(tower, run) then
			continue
		end
		local group = groups[tower.heroId]
		if not group then
			group = { heroId = tower.heroId, count = 0, readyAt = math.huge }
			groups[tower.heroId] = group
		end
		group.count += 1
		if HudKit.left(tower.rootedUntil) > 0 then
			group.rooted = true
		end
		-- A stunned or rooted hero cannot act either.
		local readyAt = math.max(tower.readyAt or 0, tower.stunnedUntil or 0, tower.rootedUntil or 0)
		if readyAt < group.readyAt then
			group.readyAt, group.towerId, group.level, group.skin = readyAt, towerId, tower.level, tower.skin
			group.total = HeroStats.specialCooldown(tower.heroId, tower.trait) / (run.speed or 1)
		end
	end
	return groups
end

-- Arrows beside the row when not every button fits. An arrow burns gold when a special that is ready hides there.
local function arrows()
	local first, last = row.AbsolutePosition.X, row.AbsolutePosition.X + row.AbsoluteSize.X
	local hidden = { false, false }
	local ready = { false, false }
	for _, entry in entries do
		local middle = entry.button.AbsolutePosition.X + entry.button.AbsoluteSize.X / 2
		local side = if middle < first then 1 elseif middle > last then 2 else nil
		if side then
			hidden[side] = true
			ready[side] = ready[side] or HudKit.left(entry.readyAt) <= 0
		end
	end
	for side, arrow in { before, after } do
		arrow.Visible = row.Visible and row.ScrollingEnabled and hidden[side]
		arrow.TextColor3 = if ready[side] then Kit.colors.gold else Kit.colors.muted
	end
end

local function layout()
	local left, right = HudKit.corners()
	local free = HudKit.width(screen) - left - right
	local overflow = content > free
	local width = if overflow then free - 2 * ARROW else content
	local offset = HudKit.dock(screen, width, left, right)
	row.Size = UDim2.fromOffset(width, SIZE + 2 * PAD)
	row.Position = UDim2.new(0.5, offset, 1, -BOTTOM)
	row.CanvasSize = UDim2.fromOffset(if overflow then content else 0, 0)
	row.ScrollingEnabled = overflow
	if not overflow then
		row.CanvasPosition = Vector2.zero
	end
	local middle = -BOTTOM - SIZE / 2 - PAD
	before.Position = UDim2.new(0.5, offset - width / 2 - ARROW / 2, 1, middle)
	after.Position = UDim2.new(0.5, offset + width / 2 + ARROW / 2, 1, middle)
end

local function tick()
	for _, entry in entries do
		entry.tick(HudKit.left(entry.readyAt), entry.total)
	end
	arrows()
end

local function visibility()
	local selection = Store.get("selection")
	-- They hang over the lowest spots of the map, so they make room while the player picks one.
	row.Visible = Store.get("fighting") ~= true and not (selection and selection.kind == "place")
	layout()
	arrows()
end

local function refresh(run)
	if not run then
		return
	end
	local groups, list, key = groupsOf(run), {}, {}
	for _, heroId in Heroes.ORDER do
		local group = groups[heroId]
		if group then
			table.insert(list, group)
			table.insert(key, `{heroId}:{group.level}:{group.skin}`)
		end
	end
	local keyText = table.concat(key, ",")
	if keyText ~= entryKey then
		entryKey = keyText
		Kit.clear(row)
		entries = {}
		for index, group in list do
			local entry = {}
			entry.button, entry.tick = Specials.button(
				{
					Name = group.heroId,
					Size = UDim2.fromOffset(SIZE, SIZE),
					LayoutOrder = index,
					Parent = row,
				},
				group.heroId,
				group.level,
				group.skin,
				function()
					HudKit.request("special", { towerId = entry.towerId })
				end
			)
			entry.count = Kit.title({
				Text = "",
				TextSize = 28,
				Size = UDim2.fromOffset(36, 28),
				Position = UDim2.new(1, -34, 1, -28),
				ZIndex = 5,
				Parent = entry.button,
			})
			entry.rooted = Kit.make("Frame", {
				Name = "Rooted",
				BackgroundColor3 = Color3.fromRGB(54, 78, 34),
				Size = UDim2.fromOffset(34, 34),
				ZIndex = 6,
				Visible = false,
				Parent = entry.button,
			}, { Kit.corner(6), Kit.rim(2, Color3.fromRGB(170, 220, 110)) })
			Icons.create("roots", 28, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 7,
				Parent = entry.rooted,
			})
			if index == 1 then
				HudKit.key(entry.button, "Q", UDim2.new(0.5, 0, 0, 10))
			end
			entries[index] = entry
		end
		HudKit.anchors.special = if entries[1] then entries[1].button else nil
	end
	for index, group in list do
		local entry = entries[index]
		entry.towerId, entry.readyAt, entry.total = group.towerId, group.readyAt, group.total
		entry.count.Text = if group.count > 1 then `x{group.count}` else ""
		entry.rooted.Visible = group.rooted == true
	end
	content = if #list > 0 then #list * (SIZE + GAP) - GAP + 2 * PAD else 0
	layout()
	tick()
end

local function arrow(root: Frame, text: string): TextLabel
	return Kit.title({
		Text = text,
		TextSize = 44,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(ARROW, 60),
		Visible = false,
		Parent = root,
	})
end

function Specials.start(root: Frame)
	screen = root
	row = Kit.scroll({
		Name = "Specials",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -BOTTOM),
		Size = UDim2.fromOffset(0, SIZE + 2 * PAD),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		Parent = root,
	})
	Kit.padding(PAD).Parent = row
	Kit.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	before, after = arrow(root, "<"), arrow(root, ">")
	Store.observe("run", refresh)
	Store.observe("selection", visibility)
	Store.observe("fighting", visibility)
	Store.observe("events", function(events)
		for _, event in events or {} do
			if event.t == "rooted" or event.t == "freed" then
				refresh(Store.get("run"))
				return
			end
		end
	end)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	task.spawn(function()
		while true do
			task.wait(0.1)
			tick()
		end
	end)
end

return Specials
