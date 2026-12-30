-- Shop: star bundles, upgrades and cosmetic skins. The server does every purchase; this only asks.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Icons = require(script.Parent.Icons)
local config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config")
local Products = require(config.Products)
local Rarities = require(config.Rarities)
local Skins = require(config.Skins)

local ShopScreen = {}

local TABS = { "Stars", "Upgrades", "Skins" }
local BUNDLES = { "Stars1", "Stars2", "Stars3" }
local UPGRADES = { "Reroll", "DoubleStars", "TeamSlot", "PremiumPass" }

local root, gui, panel, scroll, starsLabel
local tabButtons = {}
local tab = "Stars"

local function send(action, payload, success)
	local ok, result = Api.request(action, payload)
	if not ok then
		Sound.play("error")
		Toast.show(tostring(result), Kit.colors.red)
	elseif success then
		Sound.play("reward")
		Toast.show(success, Kit.colors.green)
	end
end

local function owned(key, def, profile)
	if def.grant and def.grant.skin then
		return profile.skins[def.grant.skin] == true
	end
	if key == "DoubleStars" then
		return profile.flags.doubleStars == true
	end
	if key == "TeamSlot" then
		return (profile.teamSlots or 5) >= 6
	end
	if key == "PremiumPass" then
		return profile.pass.premium == true
	end
	return false
end

local function hidden(def, profile)
	return def.randomItem and profile.flags.randomItemsRestricted
end

local function card(parent, order, size)
	return Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		LayoutOrder = order,
		Size = size,
		Parent = parent,
	}, { Kit.corner(16), Kit.stroke(nil, 2) })
end

local function note(parent, order, text, height, textSize)
	return Kit.label({
		Text = text,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height or 30),
		TextSize = textSize or 20,
		Parent = parent,
	})
end

local function row(parent, order, height, cell)
	local frame = Kit.make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		Parent = parent,
	})
	if cell then
		Kit.make("UIGridLayout", {
			CellSize = cell,
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Parent = frame,
		})
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.Size = UDim2.fromScale(1, 0)
	end
	return frame
end

local function robuxButton(parent, key, def, props)
	local forSale = def.id ~= 0 or RunService:IsStudio()
	props.Parent = parent
	props.Color = Kit.colors.green
	props.Text = if forSale then `{def.robux} Robux` else "Coming soon"
	props.TextSize = props.TextSize or 22
	local button = Kit.button(props, function()
		send("buy", { productKey = key })
	end)
	if not forSale then
		Kit.setButton(button, nil, Kit.colors.gray, false)
	end
end

local function starButton(parent, key, def, props)
	local text = tostring(def.starPrice)
	local armed = false
	local button, icon
	props.Parent = parent
	props.Color = Kit.colors.orange
	props.Text = text
	props.TextSize = props.TextSize or 22
	-- Two taps, so a stray touch never spends saved stars.
	button = Kit.button(props, function()
		if not armed then
			armed = true
			button.Text = "Confirm?"
			icon.Visible = false
			task.delay(3, function()
				armed = false
				button.Text = text
				icon.Visible = true
			end)
			return
		end
		armed = false
		button.Text = text
		icon.Visible = true
		send("buyWithStars", { itemKey = key }, `{def.name} unlocked!`)
	end)
	icon = Icons.onButton(button, "star", 34)
end

-- Both price buttons side by side along the bottom of a card, or one "Owned" plate.
local function priceRow(parent, key, def, profile)
	local at = UDim2.new(0, 10, 1, -96)
	if owned(key, def, profile) then
		local plate = Kit.label({
			Text = "Owned",
			FontFace = Kit.fontBold,
			TextSize = 24,
			TextColor3 = Kit.colors.white,
			BackgroundTransparency = 0,
			BackgroundColor3 = Kit.colors.gray,
			Position = at,
			Size = UDim2.new(1, -20, 0, 86),
			Parent = parent,
		})
		Kit.corner(16).Parent = plate
		Icons.create("check", 36, { Position = UDim2.new(0, 14, 0.5, -18), Parent = plate })
	elseif def.starPrice and hidden(def, profile) then
		starButton(parent, key, def, { Position = at, Size = UDim2.new(1, -20, 0, 86) })
	elseif def.starPrice then
		robuxButton(parent, key, def, { Position = at, Size = UDim2.new(0.5, -15, 0, 86) })
		starButton(
			parent,
			key,
			def,
			{ Position = UDim2.new(0.5, 5, 1, -96), Size = UDim2.new(0.5, -15, 0, 86) }
		)
	else
		robuxButton(parent, key, def, { Position = at, Size = UDim2.new(1, -20, 0, 86) })
	end
end

local function oddsText(odds)
	local parts = {}
	for _, id in Rarities.ORDER do
		local def = Rarities.defs[id]
		table.insert(
			parts,
			`<font color="#{def.color:Lerp(Kit.colors.ink, 0.35):ToHex()}">{def.name} {math.floor(
				odds[id] * 10 + 0.5
			) / 10}%</font>`
		)
	end
	return table.concat(parts, "   ")
end

local function renderStars(profile)
	if profile.flags.randomItemsRestricted then
		note(scroll, 1, "Earn stars by playing", 120, 32)
	else
		local bundles = row(scroll, 1, 220)
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Parent = bundles,
		})
		for i, key in BUNDLES do
			local def = Products.defs[key]
			local frame = card(bundles, i, UDim2.fromOffset(310, 216))
			Kit.label({
				Text = def.name,
				FontFace = Kit.fontBold,
				TextSize = 24,
				Position = UDim2.fromOffset(0, 8),
				Size = UDim2.new(1, 0, 0, 30),
				Parent = frame,
			})
			Icons.row(
				{ Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 56), Parent = frame },
				"star",
				48,
				{
					Text = tostring(def.grant.stars),
					FontFace = Kit.fontBold,
					TextSize = 40,
					TextColor3 = Kit.colors.orange,
				}
			)
			priceRow(frame, key, def, profile)
		end
	end
	note(scroll, 2, `Summon odds ({Rarities.SUMMON_COST} stars per summon)`, 28, 22)
	note(scroll, 3, oddsText(Rarities.current(Rarities.ODDS, profile.pity)), 30, 22).RichText = true
	note(
		scroll,
		4,
		"Lucky Ticket odds: " .. oddsText(Rarities.current(Rarities.LUCKY_ODDS, profile.pity)),
		28,
		18
	).RichText =
		true
	note(
		scroll,
		5,
		`After {Rarities.PITY} summons without Epic or better, the next one is guaranteed Epic or better.`,
		28,
		18
	)
	note(scroll, 6, "Everything here can also be earned by playing.", 30, 20)
end

local function renderUpgrades(profile)
	local grid = row(scroll, 1, 0, UDim2.fromOffset(478, 190))
	for i, key in UPGRADES do
		local def = Products.defs[key]
		-- Where Robux may not lead to random items, only the star price stays.
		if hidden(def, profile) and not def.starPrice then
			continue
		end
		local frame = card(grid, i)
		Kit.label({
			Text = def.name,
			FontFace = Kit.fontBold,
			TextSize = 24,
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -20, 0, 30),
			Parent = frame,
		})
		local text = def.text
		if key == "Reroll" then
			text ..= ` (you have {profile.rerollTokens or 0})`
		end
		Kit.label({
			Text = text,
			TextSize = 18,
			Position = UDim2.fromOffset(10, 38),
			Size = UDim2.new(1, -20, 0, 50),
			Parent = frame,
		})
		priceRow(frame, key, def, profile)
	end
end

local function heroArt(parent, skin)
	local props = {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 40),
		Size = UDim2.fromOffset(110, 110),
		Parent = parent,
	}
	local ok = pcall(function()
		require(script.Parent.HeroIcon).create(props, skin.heroId, 1, skin.id)
	end)
	if not ok then
		props.BackgroundColor3 = skin.palette.primary
		Kit.make("Frame", props, { Kit.corner(55), Kit.stroke(skin.palette.accent, 8) })
	end
end

local function crystalArt(parent, color)
	Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 95),
		Size = UDim2.fromOffset(70, 70),
		Rotation = 45,
		BackgroundColor3 = color,
		Parent = parent,
	}, { Kit.corner(10), Kit.stroke(nil, 4) })
end

local function equipButton(parent, skinId, skin, profile)
	local hero = skin.kind == "hero" and profile.heroes[skin.heroId]
	local equipped
	if skin.kind == "crystal" then
		equipped = profile.crystalSkin == skinId
	else
		equipped = hero and hero.skin == skinId
	end
	local button = Kit.button({
		Text = if equipped then "Unequip" else "Equip",
		Color = if equipped then Kit.colors.purple else Kit.colors.blue,
		Position = UDim2.new(0, 10, 1, -96),
		Size = UDim2.new(1, -20, 0, 86),
		Parent = parent,
	}, function()
		local value = if equipped then nil else skinId
		if skin.kind == "crystal" then
			send("equipCrystal", { skinId = value })
		else
			send("equipSkin", { heroId = skin.heroId, skinId = value })
		end
	end)
	if skin.kind == "hero" and not hero then
		Kit.setButton(button, "Hero locked", Kit.colors.gray, false)
	end
end

local function renderSkins(profile)
	local grid = row(scroll, 1, 0, UDim2.fromOffset(236, 350))
	for i, skinId in Skins.ORDER do
		local skin = Skins.defs[skinId]
		local has = profile.skins[skinId] == true
		local frame = card(grid, i)
		Kit.label({
			Text = skin.name,
			FontFace = Kit.fontBold,
			TextSize = 20,
			Position = UDim2.fromOffset(4, 6),
			Size = UDim2.new(1, -8, 0, 30),
			Parent = frame,
		})
		if skin.kind == "crystal" then
			crystalArt(frame, skin.color)
		else
			heroArt(frame, { id = skinId, heroId = skin.heroId, palette = skin.palette })
		end
		if has then
			Kit.label({
				Text = "Owned",
				TextSize = 18,
				Position = UDim2.new(0, 0, 1, -126),
				Size = UDim2.new(1, 0, 0, 24),
				Parent = frame,
			})
			equipButton(frame, skinId, skin, profile)
		elseif skin.source == "shop" then
			local key = "Skin_" .. skinId
			local def = Products.defs[key]
			robuxButton(
				frame,
				key,
				def,
				{ Position = UDim2.new(0, 10, 1, -188), Size = UDim2.new(1, -20, 0, 86) }
			)
			if def.starPrice then
				starButton(
					frame,
					key,
					def,
					{ Position = UDim2.new(0, 10, 1, -96), Size = UDim2.new(1, -20, 0, 86) }
				)
			end
		else
			Kit.label({
				Text = "Battle Pass reward",
				TextSize = 20,
				Position = UDim2.new(0, 10, 1, -96),
				Size = UDim2.new(1, -20, 0, 86),
				Parent = frame,
			})
		end
	end
end

local RENDER = { Stars = renderStars, Upgrades = renderUpgrades, Skins = renderSkins }

local function render()
	for name, button in tabButtons do
		button.BackgroundColor3 = if name == tab then Kit.colors.blue else Kit.colors.gray
	end
	Kit.clear(scroll)
	local profile = Store.get("profile")
	starsLabel.Text = if profile then tostring(profile.stars) else ""
	if profile then
		RENDER[tab](profile)
	else
		note(scroll, 1, "Loading...")
	end
end

local function close()
	Store.set("screen", nil)
end

local function update()
	local open = Store.get("screen") == "Shop" and Store.get("run") == nil
	if open == gui.Enabled then
		return
	end
	if open then
		render()
		Kit.popIn(panel)
	end
	gui.Enabled = open
end

function ShopScreen.start()
	root, gui = Kit.screen("Shop", 10)
	gui.Enabled = false
	Kit.backdrop({ Parent = root })
	local content
	content, panel = Kit.panel(root, "Shop", Vector2.new(1040, 600), close, Kit.colors.orange)
	local purse = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paper,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -94, 0, 12),
		Size = UDim2.fromOffset(170, 48),
		Parent = panel,
	}, { Kit.corner(24), Kit.stroke() })
	Icons.create("star", 38, { Position = UDim2.fromOffset(8, 5), Parent = purse })
	starsLabel = Kit.label({
		FontFace = Kit.fontBold,
		TextSize = 28,
		Position = UDim2.fromOffset(48, 0),
		Size = UDim2.new(1, -60, 1, 0),
		Parent = purse,
	})
	for i, name in TABS do
		tabButtons[name] = Kit.button({
			Text = name,
			Position = UDim2.fromOffset((i - 1) * 200, 0),
			Size = UDim2.fromOffset(188, 86),
			Parent = content,
		}, function()
			Sound.play("click")
			tab = name
			scroll.CanvasPosition = Vector2.zero
			render()
		end)
	end
	scroll =
		Kit.scroll({ Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 1, -120), Parent = content })
	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll }
	)
	Kit.make("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 14),
		Parent = scroll,
	})
	Kit.label({
		Text = "Private servers: use the Servers tab on the game page",
		TextSize = 18,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 24),
		Parent = content,
	})

	Store.observe("screen", update)
	Store.observe("run", update)
	Store.observe("profile", function()
		if gui.Enabled then
			render()
		end
	end)
end

return ShopScreen
