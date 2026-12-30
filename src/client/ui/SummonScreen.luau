-- Summoning with all odds on screen. The server picks the hero, this only shows what it answered.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Icons = require(script.Parent.Icons)

local SummonScreen = {}

local view, odds, controls, overlay, stage
local showLucky = false
local reveal = 0 -- current reveal; raising it cancels the running animation
local skip = false
local revealDone = false
local hidden = {} -- parts of the hero card that have not popped in yet

local function showAll()
	for _, piece in hidden do
		piece.Visible = true
	end
	table.clear(hidden)
end

local function oddsLine(table_): string
	local parts = {}
	for _, id in Rarities.ORDER do
		table.insert(parts, `{Rarities.defs[id].name} {ScreenUtil.percent(table_[id])}`)
	end
	return table.concat(parts, "  ")
end

local function heroesOf(rarityId: string): { string }
	local list = {}
	for _, heroId in Heroes.ORDER do
		if Heroes.defs[heroId].rarity == rarityId then
			table.insert(list, heroId)
		end
	end
	return list
end

local function renderOdds()
	Kit.clear(odds)
	local pity = (Store.get("profile") or {}).pity
	local current = Rarities.current(if showLucky then Rarities.LUCKY_ODDS else Rarities.ODDS, pity)
	for i, lucky in { false, true } do
		Kit.button({
			Text = if lucky then "Lucky chances" else "Normal chances",
			Color = if lucky == showLucky then Kit.colors.ink else Kit.colors.gray,
			TextSize = 20,
			Size = UDim2.fromOffset(264, 80),
			Position = UDim2.fromOffset((i - 1) * 276, 0),
			Parent = odds,
		}, function()
			showLucky = lucky
			view.render()
		end)
	end
	for i, rarityId in Rarities.ORDER do
		local rarity = Rarities.defs[rarityId]
		local row = ScreenUtil.card({
			Size = UDim2.fromOffset(540, 96),
			Position = UDim2.fromOffset(0, 88 + (i - 1) * 102),
			Parent = odds,
		})
		local chip = Kit.make("Frame", {
			Size = UDim2.fromOffset(150, 84),
			Position = UDim2.fromOffset(6, 6),
			BackgroundColor3 = rarity.color,
			Parent = row,
		}, { Kit.corner(12) })
		Kit.title({
			Text = `{rarity.name}\n{ScreenUtil.percent(current[rarityId])}`,
			TextSize = 24,
			Size = UDim2.fromScale(1, 1),
			Parent = chip,
		})
		local heroes = heroesOf(rarityId)
		local lines = {}
		for _, heroId in heroes do
			table.insert(
				lines,
				`{Heroes.defs[heroId].name} {ScreenUtil.percent(current[rarityId] / #heroes)}`
			)
		end
		Kit.label({
			Text = table.concat(lines, "\n"),
			TextSize = if #lines > 3 then 18 else 20,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(170, 2),
			Size = UDim2.new(1, -178, 1, -4),
			Parent = row,
		})
	end
end

local function star(parent: Instance, size: number): Frame
	return Icons.create(
		"star",
		size,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Parent = parent },
		Kit.colors.gold
	)
end

local function hideReveal()
	reveal += 1
	table.clear(hidden)
	overlay.Visible = false
	Kit.clear(stage)
end

local function showHero(result)
	Kit.clear(stage)
	local def = Heroes.defs[result.heroId]
	local rarity = Rarities.defs[result.rarity]
	if not def or not rarity then
		return
	end
	local card = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 460),
		BackgroundColor3 = Kit.colors.paper,
		Parent = stage,
	}, { Kit.corner(24), Kit.stroke(rarity.color, 8) })
	card.ZIndex = 1
	Kit.rays(stage, rarity.color, 1100)
	local title = Kit.title({
		Text = rarity.name,
		TextColor3 = rarity.color,
		TextSize = 34,
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 44),
		Parent = card,
	})
	local owned = (Store.get("profile") or {}).heroes
	local art = ScreenUtil.heroIcon(
		{ Size = UDim2.fromOffset(230, 230), Position = UDim2.fromOffset(105, 62), Parent = card },
		result.heroId,
		1,
		owned and owned[result.heroId] and owned[result.heroId].skin
	)
	local name = Kit.label({
		Text = def.name,
		FontFace = Kit.fontBold,
		TextSize = 34,
		Position = UDim2.fromOffset(10, 298),
		Size = UDim2.new(1, -20, 0, 44),
		Parent = card,
	})
	local outcome = if result.isNew
		then "NEW!"
		elseif (result.refund or 0) > 0 then `Duplicate: {result.refund} stars back`
		else "+1 copy"
	if result.pity then
		outcome ..= " (guaranteed)"
	end
	local note = Kit.label({
		Text = outcome,
		FontFace = Kit.fontBold,
		TextSize = if result.isNew then 34 else 24,
		TextColor3 = if result.isNew then Kit.colors.orange else Kit.colors.ink,
		Position = UDim2.fromOffset(10, 346),
		Size = UDim2.new(1, -20, 0, 46),
		Parent = card,
	})
	Kit.label({
		Text = "Tap to continue",
		TextColor3 = Kit.colors.gray,
		Position = UDim2.fromOffset(10, 410),
		Size = UDim2.new(1, -20, 0, 32),
		Parent = card,
	})
	Kit.popIn(card)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local token = reveal
	for i, piece in { title, art, name, note } do
		piece.Visible = false
		table.insert(hidden, piece)
		task.delay(i * 0.16, function()
			if token == reveal and not piece.Visible then
				piece.Visible = true
				Kit.bump(piece, if result.isNew and piece == note then 1.5 else 1.2)
			end
		end)
	end
	task.delay(0.7, function()
		if token == reveal then
			table.clear(hidden)
		end
	end)
end

local function play(result)
	hideReveal()
	local token = reveal
	skip, revealDone = false, false
	overlay.Visible = true
	local rarity = Rarities.defs[result.rarity]
	if not GuiService.ReducedMotionEnabled then
		local shaking = star(stage, 220)
		shaking.Position = UDim2.fromScale(0.5, 0.5)
		for step = 1, 24 do
			if skip or token ~= reveal then
				break
			end
			local strength = step / 24
			local side = if step % 2 == 0 then 1 else -1
			shaking.Rotation = side * 18 * strength
			shaking.Position = UDim2.new(0.5, side * 16 * strength, 0.5, 0)
			shaking.Size = UDim2.fromOffset(220 + 80 * strength, 220 + 80 * strength)
			task.wait(0.05)
		end
		if token ~= reveal then
			return
		end
		if not skip and rarity then
			Kit.clear(stage)
			local flash = Kit.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(3, 3),
				BackgroundColor3 = rarity.color,
				Parent = stage,
			})
			TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.wait(0.3)
			if token ~= reveal then
				return
			end
		end
	end
	showHero(result)
	revealDone = true
end

local function summon(lucky: boolean)
	showLucky = lucky
	view.render()
	local ok, result = ScreenUtil.request("summon", { lucky = lucky })
	if ok and view.open and type(result) == "table" then
		-- Not inside the button callback, so the button is free while the animation runs.
		task.spawn(play, result)
	end
end

local function renderControls()
	Kit.clear(controls)
	local profile = Store.get("profile") or {}
	local stars, tickets = profile.stars or 0, profile.luckyTickets or 0
	Kit.label({
		Text = `You have {stars} stars and {tickets} lucky tickets`,
		FontFace = Kit.fontBold,
		TextSize = 22,
		Size = UDim2.new(1, 0, 0, 56),
		Parent = controls,
	})
	local art = star(controls, 130)
	art.Position = UDim2.fromOffset(234, 130)

	local left = Rarities.PITY - (profile.pity or 0)
	Kit.label({
		Text = if left > 0
			then `Epic or better guaranteed within {left + 1} summons`
			else "Your next summon is guaranteed Epic or better!",
		FontFace = Kit.fontBold,
		TextSize = 22,
		Position = UDim2.fromOffset(0, 202),
		Size = UDim2.new(1, 0, 0, 56),
		Parent = controls,
	})

	local normal = Kit.button({
		Name = "Summon",
		Text = `Summon\n{Rarities.SUMMON_COST} stars`,
		Color = Kit.colors.purple,
		TextSize = 30,
		Size = UDim2.new(1, -8, 0, 92),
		Position = UDim2.fromOffset(4, 266),
		Parent = controls,
	}, function()
		summon(false)
	end)
	Icons.onButton(normal, "summon", 48)
	Kit.setButton(normal, nil, nil, stars >= Rarities.SUMMON_COST)

	local lucky = Kit.button({
		Name = "Lucky",
		Text = `Lucky summon\n{Rarities.SUMMON_COST} stars + 1 ticket`,
		Color = Kit.colors.green,
		TextSize = 28,
		Size = UDim2.new(1, -8, 0, 92),
		Position = UDim2.fromOffset(4, 368),
		Parent = controls,
	}, function()
		summon(true)
	end)
	Icons.onButton(lucky, "ticket", 48)
	Kit.setButton(lucky, nil, nil, stars >= Rarities.SUMMON_COST and tickets >= 1)

	Kit.label({
		Text = `Lucky: {oddsLine(Rarities.current(Rarities.LUCKY_ODDS, profile.pity))}\nTickets come from Hard and Nightmare wins.`,
		TextSize = 17,
		Position = UDim2.fromOffset(0, 464),
		Size = UDim2.new(1, 0, 0, 52),
		Parent = controls,
	})
end

function SummonScreen.start()
	view = ScreenUtil.modal("Summon", "Summon heroes", Kit.colors.purple)
	odds = ScreenUtil.box({ Size = UDim2.fromOffset(540, 504), Parent = view.content })
	controls = ScreenUtil.box({
		Position = UDim2.fromOffset(552, 0),
		Size = UDim2.fromOffset(468, 516),
		Parent = view.content,
	})

	overlay = Kit.make("TextButton", {
		Name = "Reveal",
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 5,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.15,
		Parent = view.root,
	})
	-- Third of the oversized overlay, so the stage lines up with the screen again.
	stage = ScreenUtil.box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 / 3, 1 / 3),
		Parent = overlay,
	})
	overlay.Activated:Connect(function()
		if revealDone and #hidden > 0 then
			showAll()
		elseif revealDone then
			hideReveal()
		else
			skip = true
		end
	end)

	view.start(function()
		renderOdds()
		renderControls()
	end, function()
		showLucky = false
		hideReveal()
	end)
end

return SummonScreen
