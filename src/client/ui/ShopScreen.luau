-- Shop: star bundles, upgrades and cosmetic skins. The server does every purchase; this only asks.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Products = require(Shared.config.Products)
local Rarities = require(Shared.config.Rarities)
local Skins = require(Shared.config.Skins)
local Wardrobe = require(Shared.Wardrobe)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local ShopScreen = {}

local TABS = { "Stars", "Upgrades", "Skins" }
local BUNDLES = { "Stars1", "Stars2", "Stars3" }
local UPGRADES = { "Reroll", "DoubleStars", "TeamSlot", "PremiumPass" }
local UPGRADE_ICONS = { Reroll = "summon", DoubleStars = "star", TeamSlot = "team", PremiumPass = "pass" }
local BUTTON = 86

local view, body
local tabButtons = {}
local tab = "Stars"
local pool = ModelView.pool()

local function owned(key, def, profile): boolean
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

local function hidden(def, profile): boolean
	return def.randomItem and profile.flags.randomItemsRestricted
end

local function robuxButton(parent, key, def, props)
	local forSale = def.id ~= 0 or RunService:IsStudio()
	props.Parent = parent
	props.Color = Kit.colors.green
	props.Text = if forSale then `{def.robux} Robux` else "Coming soon"
	props.TextSize = 29
	local button = Kit.button(props, function()
		ScreenUtil.request("buy", { productKey = key })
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
	props.TextSize = 29
	local function disarm()
		armed = false
		button.Text = text
		icon.Visible = true
	end
	-- Two taps, so a stray touch never spends saved stars.
	button = Kit.button(props, function()
		if not armed then
			armed = true
			button.Text = "Confirm?"
			icon.Visible = false
			task.delay(3, disarm)
			return
		end
		disarm()
		ScreenUtil.request("buyWithStars", { itemKey = key }, `{def.name} unlocked!`)
	end)
	icon = Icons.onButton(button, "star", 34)
end

-- The prices along the bottom of a card, or that it is yours. `stacked` puts two prices above each other.
local function prices(parent, key, def, profile, stacked: boolean?)
	local function at(slot: number, count: number)
		if stacked then
			return {
				Position = UDim2.new(0, 10, 1, -(BUTTON + 8) * (count - slot + 1)),
				Size = UDim2.new(1, -20, 0, BUTTON),
			}
		end
		return {
			Position = UDim2.new((slot - 1) / count, 10, 1, -BUTTON - 10),
			Size = UDim2.new(1 / count, -20, 0, BUTTON),
		}
	end
	if owned(key, def, profile) then
		local spot = at(1, 1)
		spot.Parent = parent
		Icons.row(spot, "check", 34, { Text = "Yours", FontFace = Kit.fontBold, TextSize = 28 })
	elseif not def.starPrice then
		robuxButton(parent, key, def, at(1, 1))
	elseif hidden(def, profile) then
		starButton(parent, key, def, at(1, 1))
	else
		robuxButton(parent, key, def, at(1, 2))
		starButton(parent, key, def, at(2, 2))
	end
end

local function oddsStrip(y: number, caption: string, odds)
	local strip = ScreenUtil.box({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = body,
	})
	ScreenUtil.line({
		Text = caption,
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(0.24, 1),
		Parent = strip,
	})
	for i, id in Rarities.ORDER do
		local rarity = Rarities.defs[id]
		ScreenUtil.line({
			Text = `{rarity.name} {ScreenUtil.percent(odds[id])}`,
			TextSize = 23,
			TextColor3 = rarity.color:Lerp(Kit.colors.white, 0.25),
			Position = UDim2.fromScale(0.24 + (i - 1) * 0.19, 0),
			Size = UDim2.fromScale(0.19, 1),
			Parent = strip,
		})
	end
end

local function renderStars(profile)
	if profile.flags.randomItemsRestricted then
		Kit.label({
			Text = "Earn stars by playing",
			TextSize = 34,
			Size = UDim2.new(1, 0, 0, 200),
			Parent = body,
		})
	else
		for i, key in BUNDLES do
			local def = Products.defs[key]
			local card = ScreenUtil.card({
				Name = key,
				Position = UDim2.new((i - 1) / 3, (i - 1) * 4, 0, 0),
				Size = UDim2.new(1 / 3, -8, 0, 268),
				ClipsDescendants = true,
				Parent = body,
			}, Kit.colors.gold, i == 3)
			Scene.image("glow", {
				Position = UDim2.new(0.5, 0, 0, 92),
				Size = UDim2.fromOffset(280 + i * 90, 210 + i * 50),
				ImageColor3 = Kit.colors.gold,
				ImageTransparency = 0.72 - i * 0.12,
				Parent = card,
			})
			ScreenUtil.line({
				Text = def.name,
				TextSize = 27,
				Position = UDim2.fromOffset(8, 10),
				Size = UDim2.new(1, -16, 0, 34),
				Parent = card,
			})
			Icons.row(
				{ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 84), Parent = card },
				"star",
				52 + i * 10,
				{
					Text = tostring(def.grant.stars),
					FontFace = Kit.fontBold,
					TextSize = 60,
					TextColor3 = Kit.colors.gold,
				}
			)
			prices(card, key, def, profile)
		end
	end
	oddsStrip(286, `Summon, {Rarities.SUMMON_COST} stars`, Rarities.current(Rarities.ODDS, profile.pity))
	oddsStrip(320, "With a Lucky Ticket", Rarities.current(Rarities.LUCKY_ODDS, profile.pity))
	Kit.label({
		Text = `After {Rarities.PITY} summons without Epic or better, the next one is guaranteed Epic or better. Everything here can also be earned by playing.`,
		TextSize = 22,
		TextColor3 = Kit.colors.muted,
		Position = UDim2.fromOffset(0, 356),
		Size = UDim2.new(1, 0, 0, 52),
		Parent = body,
	})
end

local function renderUpgrades(profile)
	local shown = {}
	for _, key in UPGRADES do
		local def = Products.defs[key]
		-- Where Robux may not lead to random items, only the star price stays.
		if not hidden(def, profile) or def.starPrice then
			table.insert(shown, key)
		end
	end
	for i, key in shown do
		local def = Products.defs[key]
		local card = ScreenUtil.card({
			Name = key,
			Position = UDim2.new((i - 1) / #shown, (i - 1) * 3, 0, 0),
			Size = UDim2.new(1 / #shown, -9, 0, 376),
			ClipsDescendants = true,
			Parent = body,
		}, Kit.colors.edge)
		Scene.image("glow", {
			Position = UDim2.new(0.5, 0, 0, 46),
			Size = UDim2.fromOffset(330, 230),
			ImageColor3 = Kit.colors.gold,
			ImageTransparency = 0.6,
			Parent = card,
		})
		Icons.create(UPGRADE_ICONS[key], 62, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 44),
			Parent = card,
		}, Kit.colors.gold)
		ScreenUtil.line({
			Text = def.name,
			TextSize = 28,
			Position = UDim2.fromOffset(8, 80),
			Size = UDim2.new(1, -16, 0, 36),
			Parent = card,
		})
		local text = def.text
		if key == "Reroll" then
			text ..= ` (you have {profile.rerollTokens or 0})`
		end
		Kit.label({
			Text = text,
			TextSize = 23,
			TextColor3 = Kit.colors.muted,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(12, 117),
			Size = UDim2.new(1, -24, 0, 66),
			Parent = card,
		})
		prices(card, key, def, profile, true)
	end
	Kit.label({
		Text = "Private servers: see the Servers tab on the game page.",
		TextSize = 20,
		TextColor3 = Kit.colors.muted,
		Position = UDim2.fromOffset(0, 382),
		Parent = body,
	})
end

local function crystalArt(parent: Frame, color: Color3)
	for _, shard in { { 0, 0, 62, 92 }, { -38, 20, 32, 54 }, { 40, 16, 34, 60 } } do
		local x, y, w, h = shard[1], shard[2], shard[3], shard[4]
		local light, dark = color:Lerp(Kit.colors.white, 0.45), color:Lerp(Kit.colors.ink, 0.35)
		local at = UDim2.new(0.5, x, 0, 100 + y)
		local top, bottom = h * 0.42, h * 0.58
		local function side(position, width, height, rising, tint)
			Scene.slope(parent, position, width, height, rising, tint, tint, 2)
		end
		side(at + UDim2.fromOffset(-w / 2, -top), w / 2, top, true, light)
		side(at + UDim2.fromOffset(0, -top), w / 2, top, false, color)
		side(at + UDim2.fromOffset(-w / 2, 0), w / 2, bottom, false, color)
		side(at, w / 2, bottom, true, dark)
	end
end

local function wearButton(parent, skinId, skin, profile)
	local hero = skin.kind == "hero" and profile.heroes[skin.heroId]
	local worn
	if skin.kind == "crystal" then
		worn = profile.crystalSkin == skinId
	else
		worn = hero and hero.skin == skinId
	end
	local button = Kit.button({
		Text = if worn then "TAKE OFF" else "WEAR",
		Color = if worn then Kit.colors.paperDark else Kit.colors.blue,
		TextSize = 26,
		Position = UDim2.new(0, 10, 1, -BUTTON - 10),
		Size = UDim2.new(1, -20, 0, BUTTON),
		Parent = parent,
	}, function()
		local value = if worn then nil else skinId
		if skin.kind == "crystal" then
			ScreenUtil.request("equipCrystal", { skinId = value })
		else
			ScreenUtil.request("equipSkin", { heroId = skin.heroId, skinId = value })
		end
	end)
	if skin.kind == "hero" and not hero then
		Kit.setButton(button, "Defender locked", Kit.colors.gray, false)
	end
end

local function renderSkins(profile)
	local grid = Kit.scroll({ Name = "Skins", Parent = body })
	Kit.make("UIGridLayout", {
		CellSize = UDim2.new(0.25, -14, 0, 400),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	Kit.padding(3).Parent = grid
	for i, skinId in Skins.ORDER do
		local skin = Skins.defs[skinId]
		if skin.kind == "hero" and (skin.source == "stars" or skin.source == "goal") then
			continue -- on the page of the defender itself
		end
		local color = if skin.kind == "crystal" then skin.color else skin.palette.primary
		local card = ScreenUtil.card({
			Name = skinId,
			LayoutOrder = i,
			ClipsDescendants = true,
			Parent = grid,
		}, color:Lerp(Kit.colors.gray, 0.2))
		Scene.image("glow", {
			Position = UDim2.new(0.5, 0, 0, 108),
			Size = UDim2.fromOffset(380, 300),
			ImageColor3 = color,
			ImageTransparency = 0.35,
			Parent = card,
		})
		if skin.kind == "crystal" then
			crystalArt(card, skin.color)
		else
			pool.hero({
				Name = "Skin",
				Position = UDim2.fromOffset(4, 6),
				Size = UDim2.new(1, -8, 0, 158),
				ZIndex = 2,
				Parent = card,
			}, skin.heroId, 1, skinId, { aspect = 1.4 })
		end
		ScreenUtil.line({
			Text = skin.name,
			TextSize = 25,
			Position = UDim2.fromOffset(6, 166),
			Size = UDim2.new(1, -12, 0, 34),
			ZIndex = 3,
			Parent = card,
		})
		if Wardrobe.owns(profile, skinId) then
			wearButton(card, skinId, skin, profile)
		elseif skin.source == "shop" then
			local key = "Skin_" .. skinId
			prices(card, key, Products.defs[key], profile, true)
		elseif skin.source == "stars" then
			Kit.button({
				Text = `{skin.stars} STARS`,
				Color = Kit.colors.purple,
				TextSize = 26,
				Position = UDim2.new(0, 10, 1, -BUTTON - 10),
				Size = UDim2.new(1, -20, 0, BUTTON),
				Parent = card,
			}, function()
				ScreenUtil.request("buyLook", { id = skinId }, `{skin.name} is yours!`)
			end)
		elseif skin.source == "goal" then
			Kit.label({
				Text = Wardrobe.goalText(skinId),
				TextSize = 22,
				Position = UDim2.new(0, 10, 1, -BUTTON - 44),
				Size = UDim2.new(1, -20, 0, 52),
				Parent = card,
			})
			local now, need = Wardrobe.progress(profile, skinId)
			local _, set = Kit.bar({
				Position = UDim2.new(0, 10, 1, -44),
				Size = UDim2.new(1, -20, 0, 30),
				Parent = card,
			}, Kit.colors.blue)
			set(now / need, `{now} / {need}`)
		else
			Kit.label({
				Text = "Reward of the Battle Pass",
				TextSize = 22,
				TextColor3 = Kit.colors.muted,
				Position = UDim2.new(0, 10, 1, -BUTTON - 10),
				Size = UDim2.new(1, -20, 0, BUTTON),
				Parent = card,
			})
		end
	end
end

local RENDER = { Stars = renderStars, Upgrades = renderUpgrades, Skins = renderSkins }

local function render()
	for name, button in tabButtons do
		button.BackgroundColor3 = if name == tab then Kit.colors.orange else Kit.colors.paperDark
	end
	-- Buying or wearing a skin redraws the list; it should not jump back to the top.
	local old = body:FindFirstChild("Skins")
	local scrolled = old and old.CanvasPosition
	pool.park()
	Kit.clear(body)
	local profile = Store.get("profile")
	if not profile then
		Kit.label({ Text = "Loading...", Parent = body })
		return
	end
	RENDER[tab](profile)
	local list = body:FindFirstChild("Skins")
	if scrolled and list then
		task.defer(function()
			list.CanvasPosition = scrolled
		end)
	end
end

function ShopScreen.start()
	view = ScreenUtil.stage("Shop", "The Merchant", Kit.colors.orange, true)
	for i, name in TABS do
		tabButtons[name] = Kit.button({
			Name = name,
			Text = name,
			TextSize = 27,
			Position = UDim2.new((i - 1) / 3, (i - 1) * 4, 0, 0),
			Size = UDim2.new(1 / 3, -8, 0, 80),
			Parent = view.content,
		}, function()
			tab = name
			Kit.clear(body)
			render()
		end)
	end
	body = ScreenUtil.box({
		Name = "Body",
		Position = UDim2.fromOffset(0, 94),
		Size = UDim2.new(1, 0, 1, -94),
		Parent = view.content,
	})
	view.start(render)
end

return ShopScreen
