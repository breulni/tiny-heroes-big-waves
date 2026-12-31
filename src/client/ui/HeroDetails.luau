-- The page of one hero: its four forms, what it does, its trait and its skins. Drawn inside TeamScreen.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Skins = require(Shared.config.Skins)
local Traits = require(Shared.config.Traits)
local HeroStats = require(Shared.HeroStats)
local Wardrobe = require(Shared.Wardrobe)
local Kit = require(script.Parent.Kit)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)

local HeroDetails = {}

local function left(props: Kit.Props): TextLabel
	props.TextXAlignment = Enum.TextXAlignment.Left
	return ScreenUtil.line(props)
end

local function short(value: number): string
	return (string.gsub(string.format("%.1f", value), "%.0$", ""))
end

-- At most five facts: value and caption.
local function facts(form): { { string } }
	local list = {
		{ tostring(math.floor(form.damage + 0.5)), "damage" },
		{ `{short(form.interval)}s`, "per attack" },
		{ tostring(math.floor(form.range + 0.5)), "range" },
	}
	local function add(value, text: string, caption: string)
		if value and #list < 5 then
			table.insert(list, { text, caption })
		end
	end
	add(form.targets and form.targets > 1, `{form.targets}`, "targets")
	add(form.root, `{form.root}s`, "hold")
	add(form.stun, `{form.stun}s`, "stun")
	add(form.splash, `{form.splash}`, "blast radius")
	add(form.slow, `{math.floor((form.slow or 0) * 100 + 0.5)}%`, "slow")
	add(form.pull, `{form.pull}`, "pull back")
	add(form.armorBonus, `x{form.armorBonus}`, "against armor")
	add(form.burn, `{math.floor((form.burn or 0) + 0.5)}/s`, "burn")
	return list
end

local function renderForms(body: Frame, pool, hero, onForm: (number) -> ())
	local def, color = hero.def, hero.color
	for i in def.forms do
		local isSelected = i == hero.form
		local card = ScreenUtil.card({
			Name = "Form" .. i,
			Position = UDim2.new((i - 1) * 0.25, if i == 1 then 0 else (i - 1) * 3, 0, 0),
			Size = UDim2.new(0.25, -9, 0, 176),
			Parent = body,
		}, if i == Heroes.CHAMPION then Kit.colors.gold else color, isSelected)
		pool.hero({
			Name = "Form",
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 0, 112),
			ImageColor3 = if hero.owned then Kit.colors.white else hero.shadow,
			Parent = card,
		}, hero.id, i, hero.skin, { aspect = 1.5 })
		ScreenUtil.line({
			Text = def.formNames[i],
			TextSize = 23,
			Position = UDim2.fromOffset(4, 116),
			Size = UDim2.new(1, -8, 0, 30),
			Parent = card,
		})
		ScreenUtil.line({
			Text = if i == Heroes.CHAMPION then "Champion" else `Level {i}`,
			FontFace = Kit.font,
			TextSize = 20,
			TextColor3 = if i == Heroes.CHAMPION then Kit.colors.gold else Kit.colors.muted,
			Position = UDim2.fromOffset(4, 144),
			Size = UDim2.new(1, -8, 0, 26),
			Parent = card,
		})
		ScreenUtil.tap(card, function()
			onForm(i)
		end)
	end
end

local function renderFacts(body: Frame, hero)
	local list = facts(HeroStats.form(hero.id, hero.form, hero.trait))
	for i, fact in list do
		local cell = ScreenUtil.box({
			Position = UDim2.new((i - 1) / #list, 0, 0, 184),
			Size = UDim2.new(1 / #list, 0, 0, 72),
			Parent = body,
		})
		ScreenUtil.line({ Text = fact[1], TextSize = 38, Size = UDim2.new(1, 0, 0, 44), Parent = cell })
		ScreenUtil.line({
			Text = fact[2],
			FontFace = Kit.font,
			TextSize = 20,
			TextColor3 = Kit.colors.muted,
			Position = UDim2.fromOffset(0, 43),
			Size = UDim2.new(1, 0, 0, 26),
			Parent = cell,
		})
	end
	local special = hero.def.special
	left({
		Text = `{special.name}, every {short(HeroStats.specialCooldown(hero.id, hero.trait))}s`,
		TextSize = 25,
		TextColor3 = Kit.colors.gold,
		Position = UDim2.fromOffset(4, 264),
		Size = UDim2.new(1, -8, 0, 32),
		Parent = body,
	})
	left({
		Text = special.text,
		FontFace = Kit.font,
		TextSize = 22,
		Position = UDim2.fromOffset(4, 296),
		Size = UDim2.new(1, -8, 0, 32),
		Parent = body,
	})
end

local function half(body: Frame, index: number, title: string, note: string): Frame
	local card = ScreenUtil.card({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new((index - 1) * 0.5, (index - 1) * 6, 1, 0),
		Size = UDim2.new(0.5, -6, 0, 172),
		Parent = body,
	})
	left({
		Text = title,
		TextSize = 25,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -24, 0, 30),
		Parent = card,
	})
	Kit.label({
		Text = note,
		TextSize = 20,
		TextColor3 = Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(12, 36),
		Size = UDim2.new(1, -24, 0, 54),
		Parent = card,
	})
	return card
end

local function renderTrait(body: Frame, profile, hero)
	local trait = hero.trait and Traits.defs[hero.trait]
	-- Every possible outcome and its chance has to be readable before paying for a reroll.
	local odds = `{table.concat(Traits.ORDER, ", ")}: {ScreenUtil.percent(100 / #Traits.ORDER)} each`
	local card = half(body, 1, if trait then `Trait: {trait.name}, {trait.text}` else "No trait yet", odds)
	local tokens = profile.rerollTokens or 0
	local button = Kit.button({
		Text = if tokens > 0 then `REROLL, 1 TOKEN OF {tokens}` else `REROLL, {Traits.REROLL_STARS} STARS`,
		Color = Kit.colors.purple,
		TextSize = 25,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(1, -20, 0, 70),
		Parent = card,
	}, function()
		ScreenUtil.request("rerollTrait", { heroId = hero.id })
	end)
	Kit.setButton(button, nil, nil, tokens > 0 or (profile.stars or 0) >= Traits.REROLL_STARS)
end

local CHIP = 118
local asked: string? -- a skin costs stars, so buying takes a second tap
local scrolled = { hero = "", at = Vector2.zero }

local function chip(list: Frame, order: number, profile, hero, skinId: string?)
	local skin = skinId and Skins.defs[skinId]
	local mine = skinId == nil or Wardrobe.owns(profile, skinId)
	local worn = hero.skin == skinId
	local color = if skin then skin.palette.primary else hero.color
	local card = ScreenUtil.card({
		Name = skinId or "Default",
		LayoutOrder = order,
		Size = UDim2.fromOffset(CHIP, 82),
		Parent = list,
	}, color, worn or (asked ~= nil and asked == skinId))
	ScreenUtil.line({
		Text = if skin then skin.name else "Default",
		TextSize = 19,
		Position = UDim2.fromOffset(4, 6),
		Size = UDim2.new(1, -8, 0, 40),
		Parent = card,
	})
	local spot = { Position = UDim2.fromOffset(5, 47), Size = UDim2.new(1, -10, 0, 28), Parent = card }
	local priceLabel: TextLabel?
	local function note(text: string, tint: Color3)
		spot.Text, spot.TextSize, spot.TextColor3 = text, 19, tint
		priceLabel = ScreenUtil.line(spot)
	end
	if worn then
		note("Wearing", Kit.colors.gold)
	elseif mine then
		note("Yours", Kit.colors.green)
	elseif skin.goal then
		local now, need = Wardrobe.progress(profile, skinId)
		local _, set = Kit.bar(spot, Kit.colors.blue)
		set(now / need, `{now}/{need}`)
	elseif skin.source == "stars" then
		note(if asked == skinId then "Tap to buy" else `{skin.stars} stars`, Kit.colors.gold)
	else
		note(if skin.source == "pass" then "Battle Pass" else "In the Shop", Kit.colors.muted)
	end
	ScreenUtil.tap(card, function()
		if worn then
			return
		elseif mine then
			ScreenUtil.request("equipSkin", { heroId = hero.id, skinId = skinId })
		elseif skin.goal then
			Toast.show(`{Wardrobe.goalText(skinId)} to earn this skin.`, Kit.colors.blue)
		elseif skin.source == "stars" then
			if asked ~= skinId then
				asked = skinId
				if priceLabel then
					priceLabel:Destroy()
				end
				note("Tap to buy", Kit.colors.white)
				return
			end
			asked = nil
			if ScreenUtil.request("buyLook", { id = skinId }, `{skin.name} is yours!`) then
				ScreenUtil.request("equipSkin", { heroId = hero.id, skinId = skinId })
			end
		else
			Toast.show(
				if skin.source == "pass"
					then "A reward of the Battle Pass."
					else "You find this skin in the Shop.",
				Kit.colors.blue
			)
		end
	end)
end

local function renderSkins(body: Frame, profile, hero)
	local worn = hero.skin and Skins.defs[hero.skin]
	local card =
		half(body, 2, if worn then `Skin: {worn.name}` else "Skin: default", "Looks only, no extra power.")
	local list = Kit.scroll({
		Name = "Skins",
		Position = UDim2.fromOffset(10, 66),
		Size = UDim2.new(1, -20, 1, -70),
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		Parent = card,
	})
	Kit.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		Parent = list,
	})
	Kit.padding(3).Parent = list
	chip(list, 0, profile, hero, nil)
	for order, skinId in Skins.ORDER do
		if Skins.defs[skinId].heroId == hero.id then
			chip(list, order + (if Wardrobe.owns(profile, skinId) then 0 else 1000), profile, hero, skinId)
		end
	end
	-- wearing a skin draws the page again; the list should not jump back
	if scrolled.hero == hero.id then
		local at = scrolled.at
		task.defer(function()
			list.CanvasPosition = at
		end)
	end
	scrolled.hero = hero.id
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrolled.at = list.CanvasPosition
	end)
end

-- hero = { id, def, color, form, owned, skin, trait, shadow }
function HeroDetails.render(body: Frame, pool, profile, hero, onForm: (number) -> ())
	renderForms(body, pool, hero, onForm)
	renderFacts(body, hero)
	if hero.owned then
		renderTrait(body, profile, hero)
		renderSkins(body, profile, hero)
	else
		local rarity = Rarities.defs[hero.def.rarity]
		half(
			body,
			1,
			"Not in your collection",
			`Summons turn up {rarity.name} defenders {ScreenUtil.percent(Rarities.ODDS[hero.def.rarity])} of the time.`
		)
	end
end

return HeroDetails
