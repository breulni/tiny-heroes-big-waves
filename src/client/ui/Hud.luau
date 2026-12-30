-- The permanent screen during a run: wave and crystal, coins, players, hero bar, special buttons and wave controls.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local HeroIcon = require(script.Parent.HeroIcon)
local Icons = require(script.Parent.Icons)
local TowerPanel = require(script.Parent.TowerPanel)

local Hud = {}

local MAX_SPECIALS = 8
local CARD_WIDTH, CARD_GAP = 92, 8
local KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
}

local localId
local root, gui
local ui = {}
local cards = {}
local specials = {}
local cardKey, specialKey
local prepClock = 0
local lastWave, lastPhase, lastRunId
local shownCoins, shownLives, shownWave
local bannerToken = 0
local inputContext

local function run()
	return Store.get("run")
end

local function request(action, payload)
	local ok, message = Api.request(action, payload)
	if not ok then
		Toast.show(tostring(message), Kit.colors.red)
	end
end

local function keyboard()
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

local function toggleHero(heroId)
	local selection = Store.get("selection")
	if selection and selection.kind == "place" and selection.heroId == heroId then
		Store.set("selection", nil)
	else
		Store.set("selection", { kind = "place", heroId = heroId })
	end
end

local function fireSpecial(entry)
	if entry and entry.towerId then
		request("special", { towerId = entry.towerId })
	end
end

-- Fires the first special that is ready and has a target; heroes without monsters in range are skipped.
local firing = false
local function fireFirstReady()
	if firing then
		return
	end
	firing = true
	local now, problem = os.clock(), nil
	for _, entry in table.clone(specials) do
		if entry.readyAt <= now then
			local ok, message = Api.request("special", { towerId = entry.towerId })
			if ok then
				problem = nil
				break
			end
			problem = message
		end
	end
	firing = false
	if problem then
		Toast.show(tostring(problem), Kit.colors.red)
	end
end

local SELECTED = Color3.fromRGB(255, 228, 130)
local TOO_EXPENSIVE = Color3.fromRGB(190, 186, 190)

local function paintCard(card)
	card.stroke.Color = if card.selected then Kit.colors.gold else Kit.colors.ink
	card.stroke.Thickness = if card.selected then 6 else 3
	card.button.BackgroundColor3 = if card.selected
		then SELECTED
		elseif card.short then TOO_EXPENSIVE
		else card.color
	card.check.Visible = card.selected
end

local function refreshSelection()
	local selection = Store.get("selection")
	local placing = selection and selection.kind == "place" and selection.heroId
	for _, card in cards do
		local selected = card.heroId == placing
		if selected and not card.selected then
			Kit.bump(card.button, 1.1)
		end
		card.selected = selected
		paintCard(card)
	end
	local profile = Store.get("profile")
	-- On the very first run the tutorial says the same thing, with a step number.
	local tutorial = profile and profile.stats.runs == 0
	ui.hint.Visible = placing ~= nil and placing ~= false and not tutorial
	-- They hang over the lowest spots of the map, so they make room while the player picks one.
	ui.specials.Visible = not placing
end

local function refreshCards()
	local current, profile = run(), Store.get("profile")
	if not current or not profile then
		return
	end

	local key = {}
	for _, heroId in profile.team do
		table.insert(key, `{heroId}:{profile.heroes[heroId] and profile.heroes[heroId].skin}`)
	end
	key = table.concat(key, ",")
	if key ~= cardKey then
		cardKey = key
		Kit.clear(ui.bar)
		cards = {}
		for index, heroId in profile.team do
			local def = Heroes.get(heroId)
			if not def then
				continue
			end
			local rarity = Rarities.defs[def.rarity]
			local color = (if rarity then rarity.color else Kit.colors.gray):Lerp(Kit.colors.paper, 0.6)
			local button = Kit.button({
				Name = heroId,
				Text = "",
				Color = color,
				Size = UDim2.fromOffset(CARD_WIDTH, 128),
				LayoutOrder = index,
				Parent = ui.bar,
			}, function()
				toggleHero(heroId)
			end)
			local icon = HeroIcon.create(
				{ Size = UDim2.fromOffset(76, 64), Position = UDim2.fromOffset(8, 6), Parent = button },
				heroId,
				1,
				profile.heroes[heroId] and profile.heroes[heroId].skin
			)
			Kit.label({
				Text = def.name,
				TextSize = 14,
				Position = UDim2.fromOffset(2, 72),
				Size = UDim2.new(1, -4, 0, 30),
				Parent = button,
			})
			local priceRow, cost = Icons.row(
				{ Position = UDim2.fromOffset(0, 101), Size = UDim2.new(1, 0, 0, 24), Parent = button },
				"coin",
				22,
				{ Text = "", FontFace = Kit.fontBold, TextSize = 23 }
			)
			priceRow.Name = "Price"
			local shade = Kit.make("Frame", {
				BackgroundColor3 = Kit.colors.ink,
				BackgroundTransparency = 0.55,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
				Visible = false,
				Parent = icon,
			})
			local keyHint = Kit.title({
				Text = tostring(index),
				TextSize = 18,
				Size = UDim2.fromOffset(24, 24),
				Position = UDim2.fromOffset(2, 0),
				ZIndex = 3,
				Visible = keyboard(),
				Parent = button,
			})
			local check = Kit.make("Frame", {
				BackgroundColor3 = Kit.colors.white,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -8, 0, 6),
				Size = UDim2.fromOffset(32, 32),
				ZIndex = 4,
				Visible = false,
				Parent = button,
			}, { Kit.corner(16), Kit.stroke() })
			Icons.create("check", 24, { Position = UDim2.fromOffset(4, 4), Parent = check })
			cards[index] = {
				heroId = heroId,
				color = color,
				check = check,
				button = button,
				stroke = button:FindFirstChildOfClass("UIStroke"),
				cost = cost,
				shade = shade,
				keyHint = keyHint,
			}
		end
		refreshSelection()
	end

	for _, card in cards do
		local owned = profile.heroes[card.heroId]
		local price = TowerPanel.placeCost(card.heroId, owned and owned.trait)
		local short = current.coins < price
		card.cost.Text = tostring(price)
		card.cost.TextColor3 = if short then Color3.fromRGB(176, 30, 30) else Kit.colors.ink
		card.shade.Visible = short
		card.short = short
		paintCard(card)
	end
end

-- Darkens the top `ratio` of a round button: the part of the cooldown still to wait.
local function setSweep(entry, ratio)
	ratio = math.floor(ratio * 50 + 0.5) / 50
	if ratio == entry.ratio then
		return
	end
	entry.ratio = ratio
	entry.sweep.Visible = ratio > 0
	local edge = math.clamp(ratio, 0.002, 0.997)
	entry.gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(edge, 0),
		NumberSequenceKeypoint.new(edge + 0.001, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function tickSpecials()
	local now = os.clock()
	local keyShown = false
	for _, entry in specials do
		local left = math.max(0, entry.readyAt - now)
		local ready = left <= 0
		setSweep(entry, math.clamp(left / entry.total, 0, 1))
		entry.number.Text = if ready then "" else tostring(math.ceil(left))
		entry.stroke.Color = if ready then Kit.colors.gold else Kit.colors.ink
		entry.stroke.Thickness = if ready then 4 + math.floor(math.sin(now * 6) * 1.5 + 0.5) else 3
		local showKey = ready and not keyShown and keyboard()
		keyShown = keyShown or showKey
		entry.keyHint.Visible = showKey
	end
end

local function refreshSpecials()
	local current = run()
	if not current then
		return
	end
	local groups = {}
	for towerId, tower in current.towers do
		if not Heroes.get(tower.heroId) or not TowerPanel.canControl(tower, current) then
			continue
		end
		local group = groups[tower.heroId]
		if not group then
			group = { heroId = tower.heroId, count = 0, readyAt = math.huge }
			groups[tower.heroId] = group
		end
		group.count += 1
		local readyAt = tower.readyAt or 0
		if readyAt < group.readyAt then
			group.readyAt, group.towerId, group.level, group.skin = readyAt, towerId, tower.level, tower.skin
			group.total = TowerPanel.cooldownOf(tower) / current.speed
		end
	end

	local list, key = {}, {}
	for _, heroId in Heroes.ORDER do
		local group = groups[heroId]
		if group and #list < MAX_SPECIALS then
			table.insert(list, group)
			table.insert(key, `{heroId}:{group.level}:{group.skin}`)
		end
	end
	key = table.concat(key, ",")

	if key ~= specialKey then
		specialKey = key
		Kit.clear(ui.specials)
		specials = {}
		for index, group in list do
			local entry = { heroId = group.heroId }
			local button = Kit.button({
				Name = group.heroId,
				Text = "",
				Color = Kit.colors.paper,
				Size = UDim2.fromOffset(80, 80),
				LayoutOrder = index,
				Parent = ui.specials,
			}, function()
				fireSpecial(entry)
			end)
			button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
			-- The straight highlight would stick out of a round button.
			local gloss = button:FindFirstChild("Gloss")
			if gloss then
				gloss:Destroy()
			end
			local icon = HeroIcon.create(
				{ Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(6, 5), Parent = button },
				group.heroId,
				group.level,
				group.skin
			)
			icon:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
			entry.stroke = button:FindFirstChildOfClass("UIStroke")
			entry.sweep = Kit.make("Frame", {
				BackgroundColor3 = Kit.colors.ink,
				BackgroundTransparency = 0.3,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
				Visible = false,
				Parent = button,
			}, { Kit.corner(43) })
			entry.gradient = Kit.make("UIGradient", { Rotation = 90, Parent = entry.sweep })
			entry.number = Kit.title({
				Text = "",
				TextSize = 26,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 3,
				Parent = button,
			})
			entry.countLabel = Kit.title({
				Text = "",
				TextSize = 18,
				Size = UDim2.fromOffset(32, 22),
				Position = UDim2.new(1, -30, 1, -22),
				ZIndex = 3,
				Parent = button,
			})
			entry.keyHint = Kit.title({
				Text = "Q",
				TextSize = 18,
				TextColor3 = Kit.colors.gold,
				Size = UDim2.fromOffset(24, 22),
				Position = UDim2.fromOffset(-4, -8),
				ZIndex = 3,
				Visible = false,
				Parent = button,
			})
			specials[index] = entry
		end
	end

	for index, group in list do
		local entry = specials[index]
		entry.towerId, entry.readyAt, entry.total = group.towerId, group.readyAt, group.total
		entry.countLabel.Text = if group.count > 1 then `x{group.count}` else ""
	end
	tickSpecials()
end

local function tickPrep()
	local current = run()
	if not current or current.phase ~= "prep" or not current.prepLeft then
		ui.prep.Text = ""
		return
	end
	local left = current.prepLeft - (os.clock() - prepClock) * (current.speed or 1)
	ui.prep.Text = `Next wave in {math.max(0, math.ceil(left))}`
end

local function showBanner(text, color)
	bannerToken += 1
	local token = bannerToken
	ui.banner.Text = text
	ui.banner.BackgroundColor3 = color
	ui.banner.Visible = true
	Kit.popIn(ui.banner)
	Kit.bump(ui.banner, 1.3)
	task.delay(2.4, function()
		if token == bannerToken then
			ui.banner.Visible = false
		end
	end)
end

local function checkBanner(current)
	local started = current.phase == "wave"
		and (lastPhase ~= "wave" or lastWave ~= current.wave or lastRunId ~= current.runId)
	lastWave, lastPhase, lastRunId = current.wave, current.phase, current.runId
	if not started then
		return
	end
	if current.totalWaves and current.wave >= current.totalWaves then
		showBanner("FINAL BOSS", Kit.colors.red)
	elseif current.wave % Balance.MINI_BOSS_EVERY == 0 then
		showBanner(`Wave {current.wave} - Mini boss!`, Kit.colors.orange)
	end
end

local function refreshPlayers(current)
	local names = {}
	if #current.players > 1 then
		for _, player in current.players do
			table.insert(names, if player.userId == current.leader then `★ {player.name}` else player.name)
		end
	end
	ui.players.Text = table.concat(names, "\n")
end

-- While walking on a phone the jump button needs the bottom right corner, so the wave controls move up.
local function layoutControls()
	if Store.get("walking") and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		ui.start.Position = UDim2.new(1, -12, 1, -352)
		ui.speed.Position = UDim2.new(1, -274, 1, -352)
	else
		ui.start.Position = UDim2.new(1, -12, 1, -16)
		ui.speed.Position = UDim2.new(1, -12, 1, -114)
	end
	ui.waiting.Position = ui.start.Position
	for _, card in cards do
		card.keyHint.Visible = keyboard()
	end
	if inputContext then
		inputContext.Enabled = keyboard() and run() ~= nil
	end
end

local function refreshControls(current)
	local leader = current.leader == localId
	local prep = current.phase == "prep"
	ui.start.Visible = leader and prep
	ui.waiting.Visible = not leader and prep
	if not leader and prep then
		local name = "leader"
		for _, player in current.players do
			if player.userId == current.leader then
				name = player.name
			end
		end
		ui.waiting.Text = `Waiting for {name}`
	end
	ui.speed.Visible = leader and (prep or current.phase == "wave")
	ui.speed.Text = `{current.speed or 1}x`
end

local function flashLives()
	Kit.bump(ui.livesBar, 1.2)
	local flash = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.white,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Parent = ui.livesBar,
	}, { Kit.corner(12) })
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	task.delay(0.5, function()
		flash:Destroy()
	end)
end

-- Small motions for what changed since the last push.
local function animateChanges(current, coins, wave)
	if current.runId == lastRunId then
		if shownCoins and coins ~= shownCoins then
			Kit.bump(ui.purse, 1.1)
		end
		if shownLives and current.lives < shownLives then
			flashLives()
		end
		if shownWave and wave ~= shownWave then
			Kit.bump(ui.wave, 1.3)
		end
	end
	shownCoins, shownLives, shownWave = coins, current.lives, wave
end

local function onRun(current)
	gui.Enabled = current ~= nil
	if inputContext then
		inputContext.Enabled = keyboard() and current ~= nil
	end
	if not current then
		lastPhase, lastWave, lastRunId = nil, nil, nil
		ui.confirm.Visible = false
		ui.banner.Visible = false
		if Store.get("selection") then
			Store.set("selection", nil)
		end
		return
	end
	if current.phase == "won" or current.phase == "lost" then
		ui.confirm.Visible = false
	end
	prepClock = os.clock()
	local wave = math.max(current.wave, 1)
	ui.wave.Text = if current.totalWaves then `Wave {wave}/{current.totalWaves}` else `Wave {wave}`
	ui.setLives(current.lives / math.max(current.maxLives, 1), `{current.lives}/{current.maxLives}`)
	local coins = math.floor(current.coins)
	ui.coins.Text = tostring(coins)
	-- Before checkBanner, which moves lastRunId on.
	animateChanges(current, coins, wave)
	refreshPlayers(current)
	refreshControls(current)
	refreshCards()
	refreshSpecials()
	checkBanner(current)
	tickPrep()
end

local function buildTop()
	-- The middle of the Roblox top bar is free, so the wave and crystal go up there and leave the map alone.
	local middle = Kit.make("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 110),
		Parent = root,
	})
	local function lift()
		local inset = GuiService.TopbarInset.Height
		middle.Position = UDim2.fromOffset(0, -math.max(inset - 6, 0) / root.UIScale.Scale)
	end
	lift()
	root.UIScale:GetPropertyChangedSignal("Scale"):Connect(lift)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(lift)
	ui.wave = Kit.title({
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(250, 40),
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.25,
		Parent = middle,
	})
	Kit.corner(20).Parent = ui.wave
	local livesBar, setLives = Kit.bar({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 46),
		Size = UDim2.fromOffset(300, 30),
		Parent = middle,
	}, Kit.colors.red)
	ui.livesBar = livesBar
	ui.setLives = setLives
	local badge = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paper,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, -154, 0, 61),
		Size = UDim2.fromOffset(46, 46),
		ZIndex = 3,
		Parent = middle,
	}, { Kit.corner(23), Kit.stroke() })
	Icons.create("heart", 34, { Position = UDim2.fromOffset(6, 7), Parent = badge })
	ui.prep = Kit.title({
		Text = "",
		TextSize = 24,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 80),
		Size = UDim2.fromOffset(300, 28),
		Parent = middle,
	})

	local purse = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paper,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(92, 36),
		Size = UDim2.fromOffset(160, 56),
		Parent = root,
	}, {
		Kit.corner(28),
		Kit.stroke(),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(232, 222, 200)),
		}),
	})
	ui.purse = purse
	Icons.create("coin", 46, { Position = UDim2.fromOffset(6, 5), Parent = purse })
	ui.coins = Kit.label({
		Text = "0",
		FontFace = Kit.fontBold,
		TextSize = 36,
		Position = UDim2.fromOffset(58, 0),
		Size = UDim2.new(1, -66, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = purse,
	})

	local leave = Kit.button({
		Name = "Leave",
		Text = "Leave",
		Color = Kit.colors.red,
		TextSize = 22,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(134, 86),
		Parent = root,
	}, function()
		Store.set("selection", nil)
		ui.confirm.Visible = true
	end)
	Icons.onButton(leave, "leave", 34)
	ui.players = Kit.title({
		Text = "",
		TextSize = 18,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 100),
		Size = UDim2.fromOffset(180, 100),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = root,
	})

	ui.banner = Kit.title({
		Text = "",
		TextSize = 38,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(520, 70),
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 5,
		Parent = root,
	})
	Kit.corner(18).Parent = ui.banner
	Kit.stroke(nil, 4).Parent = ui.banner
end

local function buildBottom()
	local function row(name, bottom, height, padding)
		return Kit.make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -bottom),
			-- Sized to its content so the empty parts of the row never swallow taps on the map.
			Size = UDim2.fromOffset(0, height),
			AutomaticSize = Enum.AutomaticSize.X,
			Parent = root,
		}, {
			Kit.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, padding),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
	end
	ui.bar = row("HeroBar", 8, 128, CARD_GAP)
	ui.specials = row("Specials", 144, 80, 8)
	ui.hint = Kit.title({
		Text = "Tap a glowing spot",
		TextSize = 26,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -146),
		Size = UDim2.fromOffset(360, 34),
		Visible = false,
		Parent = root,
	})

	ui.start = Kit.button({
		Name = "StartWave",
		Text = "Start wave",
		Color = Kit.colors.green,
		TextSize = 30,
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(250, 88),
		Parent = root,
	}, function()
		request("startWave")
	end)
	Icons.onButton(ui.start, "play", 36)
	ui.speed = Kit.button({
		Name = "Speed",
		Text = "1x",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(108, 86),
		Parent = root,
	}, function()
		local current = run()
		if not current then
			return
		end
		local index = table.find(Balance.SPEEDS, current.speed) or 1
		request("setSpeed", { speed = Balance.SPEEDS[index % #Balance.SPEEDS + 1] })
	end)
	Icons.onButton(ui.speed, "speed", 34)
	ui.waiting = Kit.title({
		Text = "",
		TextSize = 22,
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(250, 88),
		Visible = false,
		Parent = root,
	})
end

local function buildConfirm()
	ui.confirm = Kit.backdrop({
		Name = "Confirm",
		Visible = false,
		ZIndex = 20,
		Parent = root,
	})
	local box = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paper,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 222),
		Parent = ui.confirm,
	}, { Kit.corner(22), Kit.stroke(nil, 4) })
	Kit.label({
		Text = "Leave this run?",
		FontFace = Kit.fontBold,
		TextSize = 32,
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 60),
		Parent = box,
	})
	Kit.button({
		Text = "Stay",
		Position = UDim2.fromOffset(20, 112),
		Size = UDim2.fromOffset(180, 86),
		Parent = box,
	}, function()
		ui.confirm.Visible = false
	end)
	Kit.button({
		Text = "Leave",
		Color = Kit.colors.red,
		Position = UDim2.fromOffset(220, 112),
		Size = UDim2.fromOffset(180, 86),
		Parent = box,
	}, function()
		ui.confirm.Visible = false
		request("leaveRun")
	end)
end

local function buildKeys()
	inputContext = Kit.make("InputContext", { Name = "HudKeys", Enabled = false })
	local function bind(name, keyCode, onPress)
		local action = Kit.make("InputAction", { Name = name, Parent = inputContext })
		Kit.make("InputBinding", { KeyCode = keyCode, Parent = action })
		action.Pressed:Connect(onPress)
	end
	for index, keyCode in KEYS do
		bind(`Hero{index}`, keyCode, function()
			if cards[index] then
				toggleHero(cards[index].heroId)
			end
		end)
	end
	bind("Special", Enum.KeyCode.Q, fireFirstReady)
	inputContext.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Hud.start()
	localId = Players.LocalPlayer.UserId
	root, gui = Kit.screen("Hud", 1)
	gui.Enabled = false
	buildTop()
	buildBottom()
	buildConfirm()
	buildKeys()
	layoutControls()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layoutControls)

	Store.observe("run", onRun)
	Store.observe("profile", function()
		refreshCards()
		refreshSelection()
	end)
	Store.observe("selection", refreshSelection)
	Store.observe("walking", layoutControls)

	task.spawn(function()
		while true do
			task.wait(0.1)
			if run() then
				tickPrep()
				tickSpecials()
			end
		end
	end)
end

return Hud
