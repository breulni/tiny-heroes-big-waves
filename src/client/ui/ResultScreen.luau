-- The end of a run, told like the end of a film: the verdict, the deeds, the reward and what comes next.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Build = require(Shared.Build)
local Classes = require(Shared.config.Classes)
local Items = require(Shared.config.Items)
local Difficulties = require(Shared.config.Difficulties)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Rarities = require(Shared.config.Rarities)
local Store = require(script.Parent.Parent.Store)
local Finale = require(script.Parent.Finale)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local MapArt = require(script.Parent.MapArt)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local ResultScreen = {}

local COLUMN = 506
local TITLE_SCALE = 1.5 -- a TextLabel stops at 100, the verdict should not
local COUNT_FROM, COUNT_TIME = 0.7, 1.1
local REVEAL_AT = 2 -- the moment the fog lifts from a new map
local BUTTONS_AT = 1.7
local CURTAIN_TIME = 8 -- never leave a player behind a curtain when a start fails silently

local localId
local root, gui, curtain
local shown -- the result on screen
local freeTaken = false
local leader, leaderName
local playerCount = 1
local buttons
local defenders = {} -- who stood in the run, for the finale
local stopFinale: (() -> ())?

local function commas(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local count
	repeat
		text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

local function setCurtain(text: string?)
	Kit.clear(curtain.root)
	curtain.gui.Enabled = text ~= nil
	curtain.serial += 1
	if not text then
		return
	end
	local serial = curtain.serial
	Scene.bleed(curtain.root)
	Scene.embers(curtain.root, 10)
	Kit.title({
		Text = text,
		FontFace = Kit.fontTitle,
		TextSize = 72,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = curtain.root,
	})
	task.delay(CURTAIN_TIME, function()
		if serial == curtain.serial then
			setCurtain(nil)
		end
	end)
end

local function toLobby(): boolean
	local ok = ScreenUtil.request("leaveRun")
	if ok then
		Store.set("result", nil)
	end
	return ok
end

local function nextMap(mapId: string)
	setCurtain(`To {Maps.defs[mapId].name}`)
	if not ScreenUtil.request("again", { mapId = mapId }) then
		setCurtain(nil)
	end
end

local renderButtons

local function freeHero()
	-- Loaded late: the summon screen is a lobby screen and may start after this one.
	local function taken()
		freeTaken = true
		renderButtons()
	end
	local ok = require(script.Parent.SummonScreen).summon("free", taken)
	local profile = Store.get("profile")
	if not ok and profile and (profile.freeSummons or 0) == 0 then
		taken()
	end
end

function renderButtons()
	local result = shown
	if not result or not buttons or not buttons.Parent then
		return
	end
	Kit.clear(buttons)
	local isLeader = leader == localId
	local together = playerCount > 1
	local options = {}
	local function add(text: string, color: Color3?, act)
		table.insert(options, { text = text, color = color, act = act })
	end
	local again = function()
		ScreenUtil.request("again")
	end
	local free = result.freeSummon and not freeTaken
	local mapId = result.nextMap
	if free then
		add("FREE DEFENDER", Kit.colors.orange, freeHero)
	end
	if mapId and Maps.get(mapId) and (isLeader or not together) then
		add("NEXT MAP", if free then nil else Kit.colors.orange, function()
			nextMap(mapId)
		end)
		if not free then
			add("PLAY AGAIN", nil, again)
		end
	elseif isLeader then
		add("PLAY AGAIN", if free then nil else Kit.colors.orange, again)
	end
	add("LOBBY", nil, toLobby)

	local total = -16
	for _, option in options do
		total += (if option.color then 400 else 210) + 16
	end
	local x = -total / 2
	for _, option in options do
		local main = option.color ~= nil
		local width = if main then 400 else 210
		local make = if main then ScreenUtil.fireButton else Kit.button
		local button = make({
			Name = option.text,
			Text = option.text,
			Color = option.color or Kit.colors.paperDark,
			TextSize = if main then 46 else 27,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0.5, x, 0.5, 0),
			Size = UDim2.fromOffset(width, if main then 100 else 88),
			Parent = buttons,
		}, option.act)
		Kit.popIn(button)
		x += width + 16
	end
	if together and not isLeader then
		Kit.label({
			Text = `Waiting for {leaderName or "the leader"} to play again`,
			TextSize = 22,
			TextColor3 = Kit.colors.muted,
			Position = UDim2.fromOffset(0, -22),
			Size = UDim2.new(1, 0, 0, 26),
			Parent = buttons,
		})
	end
end

local function label(parent: Instance, y: number, height: number, props: Kit.Props): TextLabel
	props.Position = props.Position or UDim2.fromOffset(0, y)
	props.Size = props.Size or UDim2.new(1, 0, 0, height)
	props.Parent = parent
	return Kit.label(props)
end

-- Three bare numbers with a caption. Returns the labels that count up.
local function deeds(parent: Frame, result, counters)
	local stats = result.stats or {}
	for i, entry in
		{
			{ "Monsters slain", stats.kills },
			{ "Damage dealt", stats.damage },
			{ "Defenders placed", stats.placed },
		}
	do
		local cell = ScreenUtil.box({
			Position = UDim2.fromScale((i - 1) / 3, 0),
			Size = UDim2.new(1 / 3, 0, 0, 86),
			Parent = parent,
		})
		local number = label(cell, 0, 50, { Text = "0", FontFace = Kit.fontBold, TextSize = 44 })
		label(cell, 50, 32, { Text = entry[1], TextSize = 25, TextColor3 = Kit.colors.muted })
		table.insert(counters, { label = number, value = entry[2] or 0, format = commas })
	end
end

-- Extra damage the team did because a hero set the defenders up.
local function teamwork(result): number
	local total = 0
	if type(result.team) == "table" then
		for _, member in result.team do
			total += tonumber(member.bond) or 0
		end
	end
	return total
end

-- Where the team rows start and how far apart they are: a little tighter when the teamwork line is there.
local function rows(result): (number, number)
	if teamwork(result) >= 1 then
		return 112, 54
	end
	return 98, 58
end

local function teamList(parent: Frame, result)
	local team = result.team
	if type(team) ~= "table" or #team == 0 then
		local stats = result.stats or {}
		team = {
			{
				name = Players.LocalPlayer.DisplayName,
				userId = localId,
				damage = stats.damage or 0,
				kills = stats.kills or 0,
			},
		}
	end
	team = table.clone(team)
	table.sort(team, function(a, b)
		return (a.damage or 0) > (b.damage or 0)
	end)
	local best = math.max(team[1].damage or 0, 1)
	local top, step = rows(result)
	local bond = teamwork(result)
	if bond >= 1 then
		label(parent, 83, 28, {
			Name = "Teamwork",
			Text = `Teamwork: +{commas(bond)} extra damage`,
			FontFace = Kit.fontBold,
			TextSize = 24,
			TextColor3 = Kit.colors.gold,
		})
	end
	for i, member in team do
		if i > 4 then
			break
		end
		local mine = member.userId == localId
		local row = ScreenUtil.box({
			Name = "Member" .. i,
			Position = UDim2.fromOffset(0, top + (i - 1) * step),
			Size = UDim2.new(1, 0, 0, 52),
			Parent = parent,
		})
		Kit.make("ImageLabel", {
			BackgroundColor3 = Kit.colors.paperDark,
			Image = `rbxthumb://type=AvatarHeadShot&id={math.max(member.userId or 1, 1)}&w=150&h=150`,
			Size = UDim2.fromOffset(50, 50),
			Parent = row,
		}, { Kit.corner(4), Kit.stroke(if i == 1 then Kit.colors.gold else Kit.colors.gray, 2) })
		label(row, 0, 28, {
			Text = member.name or "?",
			FontFace = Kit.fontBold,
			TextSize = 27,
			TextColor3 = if mine then Kit.colors.crystal else Kit.colors.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(62, 0),
			Size = UDim2.new(1, -320, 0, 32),
		})
		label(row, 0, 28, {
			Text = `{commas(member.damage or 0)} dmg, {commas(member.kills or 0)} kills`,
			TextSize = 24,
			TextColor3 = Kit.colors.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false,
			Position = UDim2.fromOffset(62, 0),
			Size = UDim2.new(1, -62, 0, 32),
		})
		local track = Kit.make("Frame", {
			Position = UDim2.fromOffset(62, 38),
			Size = UDim2.new(1, -62, 0, 10),
			BackgroundColor3 = Kit.colors.paperDark,
			Parent = row,
		}, { Kit.corner(3) })
		local fill = Scene.gradient(
			{ Size = UDim2.fromScale(0, 1), Parent = track },
			if i == 1 then { Kit.colors.gold, Kit.colors.orange } else { Kit.colors.crystal, Kit.colors.blue }
		)
		Kit.corner(3).Parent = fill
		task.delay(if GuiService.ReducedMotionEnabled then 0 else COUNT_FROM, function()
			Scene.tween(fill, COUNT_TIME, { Size = UDim2.fromScale((member.damage or 0) / best, 1) })
		end)
	end
end

-- How far the next summon is. Reads the profile, which already holds the stars of this run.
local function starGoal(parent: Frame, y: number)
	local holder = ScreenUtil.box({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 80),
		Parent = parent,
	})
	local text = label(holder, 0, 32, { Text = "", FontFace = Kit.fontBold, TextSize = 26 })
	local _, set = Kit.bar(
		{ Position = UDim2.fromOffset(40, 40), Size = UDim2.new(1, -80, 0, 30), Parent = holder },
		Kit.colors.purple
	)
	local disconnect
	disconnect = Store.observe("profile", function(profile)
		if not holder:IsDescendantOf(game) then
			if disconnect then
				disconnect()
			end
			return
		end
		local stars = profile and profile.stars or 0
		local short = Rarities.SUMMON_COST - stars
		text.Text = if short > 0
			then `{short} star{if short == 1 then "" else "s"} to your next summon`
			else "A summon is waiting for you"
		set(stars / Rarities.SUMMON_COST, `{stars} / {Rarities.SUMMON_COST}`)
	end)
end

-- The headline under the reward: how close it was, or which challenge is open now.
local function goalText(result): string
	if result.mode == "endless" then
		return if result.newBest then "Your best ever. The board will remember." else "How far can you go?"
	end
	if not result.won then
		local short = result.wavesShort or (result.totalWaves and result.totalWaves - result.wave)
		if short and short <= 6 then
			return if short <= 1 then "One wave short!" else `Only {short} waves short`
		end
		return "Upgrade early. The road remembers you."
	end
	local index = table.find(Difficulties.ORDER, result.difficultyId)
	local harderId = index and Difficulties.ORDER[index + 1]
	local harder = harderId and Difficulties.defs[harderId]
	if harder then
		return `Next: {harder.name}, for {Progress.winStars(result.mapId, harderId)} stars`
	end
	return "Nothing left standing."
end

local function newMap(parent: Frame, mapId: string)
	local color = MapArt.COLORS[mapId]
	local glow = Scene.image("glow", {
		Position = UDim2.fromOffset(COLUMN / 2, 130),
		Size = UDim2.fromOffset(760, 420),
		ImageColor3 = color,
		ImageTransparency = 0.85,
		Parent = parent,
	})
	MapArt.create({ Position = UDim2.new(0.5, 0, 0, 216), Parent = parent }, mapId, 196)
	local fog, lift = MapArt.fog({
		Position = UDim2.fromOffset(60, -10),
		Size = UDim2.new(1, -120, 0, 236),
		Parent = parent,
	}, 3)
	local dark = Scene.image("glow", {
		Position = UDim2.fromOffset(COLUMN / 2, 110),
		Size = UDim2.fromOffset(640, 420),
		ImageColor3 = Kit.colors.ink,
		ZIndex = 2,
		Parent = parent,
	})
	local tag = label(parent, 208, 30, {
		Text = "THE ROAD IS OPEN",
		FontFace = Kit.fontBold,
		TextSize = 23,
		TextColor3 = Kit.colors.gold,
		TextTransparency = 1,
		ZIndex = 4,
	})
	local name = label(parent, 234, 66, {
		Text = Maps.defs[mapId].name,
		FontFace = Kit.fontTitle,
		TextSize = 60,
		TextWrapped = false,
		ZIndex = 4,
	})
	-- A burning edge that runs from left to right and leaves the letters behind.
	local burn = Kit.make("UIGradient", {
		Offset = Vector2.new(-1.1, 0),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Kit.colors.text),
			ColorSequenceKeypoint.new(0.4, Kit.colors.text),
			ColorSequenceKeypoint.new(0.5, Kit.colors.gold),
			ColorSequenceKeypoint.new(0.58, Kit.colors.orange),
			ColorSequenceKeypoint.new(1, Kit.colors.orange),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.54, 0),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = name,
	})
	return function()
		lift()
		Scene.tween(dark, 1.1, { ImageTransparency = 1 })
		Scene.tween(glow, 1.4, { ImageTransparency = 0.3 })
		Scene.tween(tag, 0.6, { TextTransparency = 0 })
		Scene.tween(burn, 1.3, { Offset = Vector2.new(1.1, 0) }, Enum.EasingStyle.Sine)
		task.delay(1.6, fog.Destroy, fog)
	end
end

local function rewardRow(parent: Frame, result, counters, pieces)
	local _, stars = Icons.row(
		{ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 78), Parent = parent },
		"star",
		66,
		{ Text = "+0", FontFace = Kit.fontBold, TextSize = 66, TextColor3 = Kit.colors.gold }
	)
	table.insert(counters, {
		label = stars,
		value = result.stars or 0,
		format = function(value)
			return "+" .. commas(value)
		end,
	})
	local tickets = result.luckyTickets or 0
	if tickets > 0 then
		local row = Icons.row({
			LayoutOrder = 3,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			Parent = stars.Parent,
		}, "ticket", 48, { Text = `+{tickets}`, FontFace = Kit.fontBold, TextSize = 44 })
		table.insert(pieces, { at = 1.5, gui = row })
	end
end

-- What the hero of this player got out of it: experience and gear. One strip under the two columns.
local function growth(stage: Frame, result, pieces)
	local hero = result.hero
	if not hero then
		return
	end
	local strip = ScreenUtil.box({
		Name = "Growth",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -122),
		Size = UDim2.fromOffset(COLUMN * 2 + 40, 74),
		Parent = stage,
	})
	local before = Build.level(hero.before or hero.xp)
	local level, xp, need = Build.level(hero.xp)
	local loot = result.loot or {}
	local wide = if #loot > 0 then 0.5 else 1
	local def = Classes.defs[hero.classId]
	ScreenUtil.line({
		Text = if level > before then `{def.name} is level {level}!` else `{def.name}, level {level}`,
		TextSize = 27,
		TextColor3 = if level > before then Kit.colors.gold else def.color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(wide, -20, 0, 34),
		Parent = strip,
	})
	local _, set = Kit.bar({
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(wide, -20, 0, 32),
		Parent = strip,
	}, Kit.colors.blue)
	local gained = hero.xp - (hero.before or hero.xp)
	set(if need then xp / need else 1, if need then `+{gained} XP, {need - xp} to go` else "Highest level")
	for index, item in loot do
		if index > 2 then
			break
		end
		local shownItem = Items.defs[item.id]
		local color = Rarities.defs[shownItem.rarity].color
		local count = math.min(#loot, 2)
		local card = ScreenUtil.card({
			Name = "Loot",
			Position = UDim2.new(0.5 + (index - 1) * 0.5 / count, 0, 0, 0),
			Size = UDim2.new(0.5 / count, -8, 1, 0),
			Parent = strip,
		}, color, true)
		ScreenUtil.line({
			Text = shownItem.name,
			TextSize = 27,
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.new(1, -20, 0, 36),
			Parent = card,
		})
		ScreenUtil.line({
			Text = if item.stars
				then `Already complete: +{item.stars} stars`
				elseif item.isNew then `New {Rarities.defs[shownItem.rarity].name} {shownItem.slot}!`
				else `Now level {item.level}`,
			TextSize = 21,
			TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.4),
			Position = UDim2.fromOffset(10, 40),
			Size = UDim2.new(1, -20, 0, 28),
			Parent = card,
		})
		table.insert(pieces, { at = 1.4 + index * 0.25, gui = card, bump = 1.2 })
	end
end

-- Runs the whole scene from one loop. A tap jumps to the end.
local function direct(result, counters, pieces, sequence)
	local function settle(progress: number)
		for _, counter in counters do
			counter.label.Text = counter.format(counter.value * progress)
		end
	end
	if GuiService.ReducedMotionEnabled then
		settle(1)
		renderButtons()
		return
	end
	for _, piece in pieces do
		piece.gui.Visible = false
	end
	settle(0)
	local started = os.clock()
	local buttonsShown = false
	while shown == result do
		local elapsed = if sequence.skip then math.huge else os.clock() - started
		local progress = math.clamp((elapsed - COUNT_FROM) / COUNT_TIME, 0, 1)
		settle(1 - (1 - progress) ^ 2)
		for _, piece in pieces do
			if not piece.gui.Visible and elapsed >= piece.at then
				piece.gui.Visible = true
				Kit.bump(piece.gui, piece.bump)
			end
		end
		if not buttonsShown and elapsed >= BUTTONS_AT then
			buttonsShown = true
			renderButtons()
		end
		if sequence.reveal and elapsed >= REVEAL_AT then
			sequence.reveal()
			sequence.reveal = nil
		end
		if elapsed > REVEAL_AT + 0.5 then
			break
		end
		task.wait()
	end
end

local function build(result)
	Kit.clear(root)
	local won = result.won
	local tone = if won then Kit.colors.gold else Kit.colors.red
	local bleed = Scene.bleed(root)
	bleed.BackgroundTransparency = 0.06
	local sequence = { skip = false, reveal = nil }
	bleed.Activated:Connect(function()
		sequence.skip = true
	end)
	Scene.gradient({ Size = UDim2.fromScale(1, 0.6), Parent = bleed }, { tone }, { 0.72, 1 })
	Scene.vignette(bleed, 0.85)
	Scene.embers(bleed, 14, if won then Kit.colors.gold else Kit.colors.orange)

	local stage = ScreenUtil.box({ Name = "Stage", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = root })
	if won then
		Scene.beams(stage, UDim2.new(0.5, 0, 0, 66), Kit.colors.gold, 1700)
	end
	Scene.image("glow", {
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(1200, 380),
		ImageColor3 = if won then Kit.colors.orange else Kit.colors.red,
		ImageTransparency = 0.35,
		Parent = stage,
	})
	local title = Kit.title({
		Name = "Title",
		Text = if won then "Victory" else "Defeat",
		FontFace = Kit.fontTitle,
		TextSize = 100,
		TextWrapped = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 58),
		Size = UDim2.fromOffset(700, 110),
		Parent = stage,
	})
	Kit.make("UIGradient", {
		Rotation = 90,
		Color = if won
			then ColorSequence.new(Color3.fromRGB(255, 244, 206), Kit.colors.gold)
			else ColorSequence.new(Color3.fromRGB(255, 196, 180), Kit.colors.red),
		Parent = title,
	})
	local map = Maps.get(result.mapId)
	local difficulty = Difficulties.defs[result.difficultyId]
	local mode = if result.mode == "endless" then "Endless" else difficulty and difficulty.name or ""
	local wave = `wave {result.wave}` .. (if result.totalWaves then ` of {result.totalWaves}` else "")
	local place = label(stage, 116, 36, {
		Text = `{map and map.name or ""}, {mode}, {wave}`,
		TextSize = 28,
		TextColor3 = Kit.colors.text,
	})
	Scene.rule({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 154),
		Size = UDim2.fromOffset(900, 2),
		Parent = stage,
	}, tone)

	local counters = {}
	local pieces = { { at = 0.4, gui = place, bump = 1.05 } }
	local function column(side: number, name: string): Frame
		return ScreenUtil.box({
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, side * (COLUMN / 2 + 20), 0, 172),
			Size = UDim2.fromOffset(COLUMN, 330),
			Parent = stage,
		})
	end
	-- Calms the light behind the numbers.
	Scene.gradient({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 156),
		Size = UDim2.new(2, 0, 0, 350),
		Parent = stage,
	}, { Kit.colors.ink }, { 0.25, 0.6 })
	local left, right = column(-1, "Deeds"), column(1, "Reward")
	deeds(left, result, counters)
	teamList(left, result)

	if result.nextMap and Maps.get(result.nextMap) then
		-- The stars move under the deeds, the new land takes the whole right side.
		local top, step = rows(result)
		local reward = ScreenUtil.box({
			Position = UDim2.fromOffset(0, top + math.max(1, #(result.team or {})) * step),
			Size = UDim2.new(1, 0, 0, 78),
			Parent = left,
		})
		rewardRow(reward, result, counters, pieces)
		sequence.reveal = newMap(right, result.nextMap)
		if result.loot and #result.loot > 0 then
			Kit.make("UIScale", { Scale = 0.84, Parent = right }) -- room for the item below
		end
	else
		rewardRow(right, result, counters, pieces)
		local headline = label(right, 92, 84, {
			Text = goalText(result),
			FontFace = Kit.fontBold,
			TextSize = 36,
			TextColor3 = if won then Kit.colors.text else Kit.colors.gold,
		})
		table.insert(pieces, { at = 1.3, gui = headline })
		-- an item that was won lies where the stars for the next summon are otherwise
		local looted = result.loot ~= nil and #result.loot > 0
		if not looted then
			starGoal(right, 196)
		end
		local extra = {}
		if result.newBest then
			table.insert(extra, "New best!")
		end
		if result.unlocked then
			table.insert(extra, `Unlocked: {result.unlocked}`)
		end
		if #extra > 0 then
			local unlocked = label(right, if looted then 190 else 288, 40, {
				Text = table.concat(extra, "  "),
				FontFace = Kit.fontBold,
				TextSize = 23,
				TextColor3 = Kit.colors.crystal,
			})
			table.insert(pieces, { at = 1.6, gui = unlocked })
		end
	end

	growth(stage, result, pieces)
	buttons = ScreenUtil.box({
		Name = "Buttons",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -8),
		Size = UDim2.new(1, 0, 0, 104),
		Parent = stage,
	})
	local scale = Kit.make("UIScale", { Scale = TITLE_SCALE, Parent = title })
	if not GuiService.ReducedMotionEnabled then
		scale.Scale = TITLE_SCALE * 1.9
		Scene.tween(scale, 0.45, { Scale = TITLE_SCALE }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	end
	task.spawn(direct, result, counters, pieces, sequence)
end

-- The normal way to a harder battle: back to the lobby, with that map and difficulty chosen on the war map.
local function playHard(mapId: string)
	if toLobby() then
		Store.set("playPreset", { mapId = mapId, difficultyId = "Hard" })
		ScreenUtil.go("Play")
	end
end

local function reveal(result)
	gui.Enabled = true
	build(result)
end

local function onResult(result)
	if result == shown then
		return
	end
	shown = result
	freeTaken = false
	if stopFinale then
		stopFinale()
		stopFinale = nil
	end
	gui.Enabled = false
	buttons = nil
	Kit.clear(root)
	if not result then
		return
	end
	Store.set("selection", nil)
	if Finale.wants(result) then
		stopFinale = Finale.play(defenders, function(choice)
			stopFinale = nil
			if shown ~= result then
				return
			end
			reveal(result)
			if choice == "hard" then
				playHard(result.mapId)
			end
		end)
	else
		reveal(result)
	end
end

function ResultScreen.start()
	localId = Players.LocalPlayer.UserId
	root, gui = Kit.screen("ResultScreen", 10)
	gui.Enabled = false
	ScreenUtil.tall(gui, root)
	local curtainRoot, curtainGui = Kit.screen("Curtain", 30)
	curtainGui.Enabled = false
	curtain = { root = curtainRoot, gui = curtainGui, serial = 0 }
	Store.observe("run", function(run)
		-- Keep the last leader: the result can outlive the run table.
		if not run then
			return
		end
		local list = {}
		for _, tower in run.towers do
			table.insert(list, { heroId = tower.heroId, level = tower.level, skin = tower.skin })
		end
		defenders = list
		if curtainGui.Enabled and not Store.get("result") then
			setCurtain(nil)
		end
		local changed = leader ~= run.leader or playerCount ~= #run.players
		leader, playerCount = run.leader, #run.players
		for _, player in run.players do
			if player.userId == leader then
				leaderName = player.name
			end
		end
		if changed then
			renderButtons()
		end
	end)
	Store.observe("result", onResult)
end

return ResultScreen
