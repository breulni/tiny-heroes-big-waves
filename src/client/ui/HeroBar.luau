-- The team as cards along the bottom: tap one, then tap a glowing spot on the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local HeroStats = require(Shared.HeroStats)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local HeroIcon = require(script.Parent.HeroIcon)
local Icons = require(script.Parent.Icons)

local HeroBar = {}

-- 90 high is 46 real pixels on a small phone: low, and still a safe tap.
local WIDTH, HEIGHT, GAP = 100, 90, 6
local PORTRAIT = 55
local BOTTOM = 6
local SMALLEST = 0.9 -- how far the row may shrink on a narrow screen before it overlaps a corner
local VIEW = { yaw = 22, pitch = 8, zoom = 1.7, rise = -0.17, aspect = 1.6 }
local PRICE = Color3.fromRGB(255, 220, 140)
local TOO_EXPENSIVE = Color3.fromRGB(255, 96, 84)

local bar, hint, screen, shrink
local cards = {}
local cardKey

function HeroBar.toggle(index: number)
	local card = cards[index]
	if not card or not bar.Visible then
		return
	end
	local selection = Store.get("selection")
	if selection and selection.kind == "place" and selection.heroId == card.heroId then
		Store.set("selection", nil)
	else
		Store.set("selection", { kind = "place", heroId = card.heroId })
	end
end

local function paint(card)
	card.glow.Visible = card.selected
	card.rim.Color = if card.selected then Kit.colors.gold else card.color
	card.rim.Thickness = if card.selected then 4 else 2
	card.cancel.Visible = card.selected
	card.shade.Visible = card.short and not card.selected
	card.price.TextColor3 = if card.short then TOO_EXPENSIVE else PRICE
end

local function build(index, heroId, skin)
	local def = Heroes.get(heroId)
	local color = HeroIcon.color(heroId)
	local button = Kit.button({
		Name = heroId,
		Text = "",
		Color = Kit.colors.paperDark,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		LayoutOrder = index,
		Parent = bar,
	}, function()
		HeroBar.toggle(index)
	end)
	local rim = button:FindFirstChildOfClass("UIStroke")
	local glow = Kit.glow(button, Kit.colors.gold, UDim2.fromOffset(WIDTH * 2.4, HEIGHT * 2.2), -1)
	local icon = HeroIcon.create({
		Position = UDim2.fromOffset(4, 3),
		Size = UDim2.fromOffset(WIDTH - 8, PORTRAIT),
		Parent = button,
	}, heroId, 1, skin, { view = VIEW, bright = true })
	-- First name only, large enough to read on a phone, on a dark fade over the portrait.
	Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 36),
		ZIndex = 2,
		Parent = icon,
	}, {
		Kit.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.45, 0.15),
				NumberSequenceKeypoint.new(1, 0),
			}),
		}),
	})
	Kit.label({
		Text = string.match(def.name, "^%S+") or def.name,
		FontFace = Kit.fontBold,
		TextSize = 22,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 22),
		TextWrapped = false,
		ZIndex = 3,
		Parent = icon,
	})
	local _, price = Icons.row(
		{ Position = UDim2.fromOffset(0, PORTRAIT + 3), Size = UDim2.new(1, 0, 0, 30), Parent = button },
		"coin",
		22,
		{ Text = "", FontFace = Kit.fontBold, TextSize = 31 }
	)
	local shade = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.42,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
		Visible = false,
		Parent = icon,
	})
	local cancel = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.red,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 6, 0, -8),
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 5,
		Visible = false,
		Parent = button,
	}, { Kit.corner(5), Kit.rim(2) })
	Icons.create("close", 22, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 6,
		Parent = cancel,
	})
	HudKit.key(button, tostring(index), UDim2.fromOffset(12, 8))
	return {
		heroId = heroId,
		button = button,
		color = color:Lerp(Kit.colors.edge, 0.25),
		rim = rim,
		glow = glow,
		price = price,
		shade = shade,
		cancel = cancel,
		selected = false,
		short = false,
	}
end

local function refreshSelection()
	local selection = Store.get("selection")
	local placing = selection and selection.kind == "place" and selection.heroId or nil
	for _, card in cards do
		local selected = card.heroId == placing
		if selected and not card.selected then
			Kit.bump(card.button, 1.12)
		end
		card.selected = selected
		paint(card)
	end
	local profile = Store.get("profile")
	-- On the very first run the tutorial says the same thing.
	local tutorial = profile and profile.stats.runs == 0
	hint.Visible = placing ~= nil and not tutorial and bar.Visible
end

local function layout()
	local width = math.max(#cards * (WIDTH + GAP) - GAP, 0)
	local left, right = HudKit.corners()
	local selection = Store.get("selection")
	if selection and selection.kind == "tower" then
		left = 12 -- the hero panel ends above the cards
	end
	local free = HudKit.width(screen) - left - right
	shrink.Scale = math.clamp(free / math.max(width, 1), SMALLEST, 1)
	bar.Position = UDim2.new(0.5, HudKit.dock(screen, width * shrink.Scale, left, right), 1, -BOTTOM)
end

local function refresh()
	local run, profile = Store.get("run"), Store.get("profile")
	bar.Visible = Store.get("fighting") ~= true
	if not run or not profile then
		return
	end
	local key = {}
	for _, heroId in profile.team do
		table.insert(key, `{heroId}:{profile.heroes[heroId] and profile.heroes[heroId].skin}`)
	end
	local keyText = table.concat(key, ",")
	if keyText ~= cardKey then
		cardKey = keyText
		Kit.clear(bar)
		cards = {}
		for index, heroId in profile.team do
			if Heroes.get(heroId) then
				cards[index] = build(index, heroId, profile.heroes[heroId] and profile.heroes[heroId].skin)
			end
		end
		refreshSelection()
	end
	layout()
	for _, card in cards do
		local owned = profile.heroes[card.heroId]
		local cost = HeroStats.placeCost(card.heroId, owned and owned.trait)
		local text, short = tostring(cost), run.coins < cost
		if card.price.Text ~= text or card.short ~= short then
			card.price.Text, card.short = text, short
			paint(card)
		end
	end
end

function HeroBar.start(root: Frame)
	screen = root
	bar = Kit.make("Frame", {
		Name = "HeroBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -BOTTOM),
		-- Sized to its content so the empty parts of the row never swallow taps on the map.
		Size = UDim2.fromOffset(0, HEIGHT),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = root,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, GAP),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	shrink = Kit.make("UIScale", { Parent = bar })
	hint = Kit.title({
		Text = "Pick a spot. Blue ones are hills: +25% range",
		TextSize = 22,
		TextColor3 = Kit.colors.gold,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(HEIGHT + BOTTOM + 8)),
		Size = UDim2.fromOffset(520, 34),
		Visible = false,
		Parent = root,
	})
	HudKit.anchors.bar = bar
	Store.observe("run", refresh)
	Store.observe("profile", refresh)
	Store.observe("fighting", refresh)
	Store.observe("selection", function()
		refreshSelection()
		layout()
	end)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
end

return HeroBar
