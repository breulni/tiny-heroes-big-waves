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

local WIDTH, HEIGHT, GAP = 96, 126, 7
local PORTRAIT = 88
local PRICE = Color3.fromRGB(255, 220, 140)
local TOO_EXPENSIVE = Color3.fromRGB(255, 96, 84)

local bar, hint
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
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(WIDTH - 8, PORTRAIT),
		Parent = button,
	}, heroId, 1, skin)
	-- First name only, large enough to read on a phone, on a dark fade over the portrait.
	Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 34),
		ZIndex = 2,
		Parent = icon,
	}, { Kit.make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.1) }) })
	Kit.label({
		Text = string.match(def.name, "^%S+") or def.name,
		FontFace = Kit.fontBold,
		TextSize = 23,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 27),
		TextWrapped = false,
		ZIndex = 3,
		Parent = icon,
	})
	local _, price = Icons.row(
		{ Position = UDim2.fromOffset(0, PORTRAIT + 4), Size = UDim2.new(1, 0, 0, 28), Parent = button },
		"coin",
		22,
		{ Text = "", FontFace = Kit.fontBold, TextSize = 27 }
	)
	if def.hunt then
		-- this one leaves its spot
		Icons.create("walk", 30, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -2, 0, 2),
			ZIndex = 3,
			Parent = icon,
		})
	end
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
		Position = UDim2.new(1, 8, 0, -10),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 5,
		Visible = false,
		Parent = button,
	}, { Kit.corner(5), Kit.rim(2) })
	Icons.create("close", 24, {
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

local function refresh()
	local run, profile = Store.get("run"), Store.get("profile")
	bar.Visible = Store.get("possess") == nil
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
	bar = Kit.make("Frame", {
		Name = "HeroBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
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
	hint = Kit.title({
		Text = "Pick a glowing spot",
		TextSize = 26,
		TextColor3 = Kit.colors.gold,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -146),
		Size = UDim2.fromOffset(360, 34),
		Visible = false,
		Parent = root,
	})
	HudKit.anchors.bar = bar
	Store.observe("run", refresh)
	Store.observe("profile", refresh)
	Store.observe("possess", refresh)
	Store.observe("selection", refreshSelection)
end

return HeroBar
