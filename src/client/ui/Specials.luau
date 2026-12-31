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
local Toast = require(script.Parent.Toast)
local TowerPanel = require(script.Parent.TowerPanel)

local Specials = {}

local SIZE = 82
local MAX = 8
local WAITING = Color3.fromRGB(110, 170, 220)

local row
local entries = {}
local entryKey

-- A round portrait with ring and countdown. Also used for the hero you became.
-- tick(seconds left, total seconds) keeps it up to date.
function Specials.button(props: Kit.Props, heroId: string, level: number, skin: string?, onClick: () -> ())
	props.Color = Kit.colors.paper
	local button = HudKit.round(props, onClick)
	local portrait = HeroIcon.create({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.84, 0.84),
		Parent = button,
	}, heroId, level, skin)
	portrait:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	local shade = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.38,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = portrait,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local _, setRing, setColor = HudKit.ring(button, WAITING, 3)
	local number = Kit.title({
		Text = "",
		TextSize = 34,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
		Parent = button,
	})
	local glow = Kit.glow(button, Kit.colors.gold, UDim2.fromScale(1.9, 1.9), -1)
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
		-- A stunned hero cannot act either.
		local readyAt = math.max(tower.readyAt or 0, tower.stunnedUntil or 0)
		if readyAt < group.readyAt then
			group.readyAt, group.towerId, group.level, group.skin = readyAt, towerId, tower.level, tower.skin
			group.total = HeroStats.specialCooldown(tower.heroId, tower.trait) / (run.speed or 1)
		end
	end
	return groups
end

local function tick()
	for _, entry in entries do
		entry.tick(HudKit.left(entry.readyAt), entry.total)
	end
end

local function visibility()
	local selection = Store.get("selection")
	-- They hang over the lowest spots of the map, so they make room while the player picks one.
	row.Visible = Store.get("fighting") ~= true and not (selection and selection.kind == "place")
end

local function refresh(run)
	if not run then
		return
	end
	local groups, list, key = groupsOf(run), {}, {}
	for _, heroId in Heroes.ORDER do
		local group = groups[heroId]
		if group and #list < MAX then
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
				TextSize = 24,
				Size = UDim2.fromOffset(34, 24),
				Position = UDim2.new(1, -28, 1, -24),
				ZIndex = 5,
				Parent = entry.button,
			})
			if index == 1 then
				HudKit.key(entry.button, "Q", UDim2.fromScale(0.5, 0.02))
			end
			entries[index] = entry
		end
		HudKit.anchors.special = if entries[1] then entries[1].button else nil
	end
	for index, group in list do
		local entry = entries[index]
		entry.towerId, entry.readyAt, entry.total = group.towerId, group.readyAt, group.total
		entry.count.Text = if group.count > 1 then `x{group.count}` else ""
	end
	tick()
end

function Specials.start(root: Frame)
	row = Kit.make("Frame", {
		Name = "Specials",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -144),
		Size = UDim2.fromOffset(0, SIZE),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = root,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	Store.observe("run", refresh)
	Store.observe("selection", visibility)
	Store.observe("fighting", visibility)
	task.spawn(function()
		while true do
			task.wait(0.1)
			tick()
		end
	end)
end

return Specials
