-- The world map with a battle plan beside it: pick a place and difficulty, march alone or gather a party.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Difficulties = require(Shared.config.Difficulties)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Store = require(script.Parent.Parent.Store)
local HeroPick = require(script.Parent.HeroPick)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local MapArt = require(script.Parent.MapArt)
local RunInfo = require(script.Parent.RunInfo)
local ModelView = require(script.Parent.ModelView)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)
local WorldMap = require(script.Parent.WorldMap)

local PlayScreen = {}

local PANEL = 424
local PAD = 16
local INNER = PANEL - 2 * PAD

local selected = { mapId = Maps.ORDER[1], difficultyId = Difficulties.ORDER[1], endless = false }
local friendsOnly = false
local gathering = false -- the panel shows the parties instead of the battle plan
local view, map, plan, portrait
local portraitOf

local function wins()
	local profile = Store.get("profile")
	return profile and profile.wins
end

local function start(solo: boolean)
	local lobby = Store.get("lobby")
	local mapId, difficultyId = selected.mapId, selected.difficultyId
	if selected.endless then
		mapId, difficultyId = lobby and lobby.endlessMap or Maps.ORDER[1], Difficulties.ORDER[1]
	end
	local order = {
		mapId = mapId,
		difficultyId = difficultyId,
		mode = if selected.endless then "endless" else "story",
		privacy = if friendsOnly and not solo then "friends" else "open",
		solo = solo,
	}
	HeroPick.open(function()
		if ScreenUtil.request("createParty", order) then
			ScreenUtil.close()
		end
	end)
end

-- What keeps the current choice closed, nil when it is open.
local function blocked(): string?
	if selected.endless then
		return if Progress.isEndlessUnlocked(wins()) then nil else Progress.endlessRequirement()
	end
	return Progress.requirement(wins(), selected.mapId, selected.difficultyId)
end

local function endlessMap(): string
	local lobby = Store.get("lobby")
	return lobby and lobby.endlessMap or Maps.ORDER[1]
end

-- The boss of the selected map looms behind its name. Only rebuilt when the map changes.
local function drawPortrait()
	local mapId = if selected.endless then endlessMap() else selected.mapId
	if portraitOf == mapId then
		return
	end
	portraitOf = mapId
	Kit.clear(portrait)
	local color = MapArt.COLORS[mapId] or Kit.colors.edge
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(1.7, 1.9),
		ImageColor3 = color,
		ImageTransparency = 0.35,
		Parent = portrait,
	})
	local size = { Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -120, 1, 0), Parent = portrait }
	local boss, turn = ModelView.monster(
		size,
		Maps.defs[mapId].monsters.final,
		{ yaw = 20, pitch = 4, zoom = 1.3, aspect = 1.5, rise = -0.08 }
	)
	if boss and turn then
		ModelView.sway(boss, turn, 14, 14)
	else
		MapArt.create({ Position = UDim2.fromScale(0.42, 0.92), Parent = portrait }, mapId, 164)
	end
	Scene.gradient({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.55),
		ZIndex = 3,
		Parent = portrait,
	}, { Kit.colors.ink }, { 1, 0.05 })
end

local function text(props: Kit.Props): TextLabel
	props.Parent = plan
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return Kit.label(props)
end

local function difficultyTile(index: number, difficultyId: string)
	local def = Difficulties.defs[difficultyId]
	local need = Progress.requirement(wins(), selected.mapId, difficultyId)
	local isSelected = selected.difficultyId == difficultyId
	local width = (INNER - 16) / 3
	local tile = ScreenUtil.card({
		Name = difficultyId,
		Position = UDim2.fromOffset(PAD + (index - 1) * (width + 8), 272),
		Size = UDim2.fromOffset(width, 106),
		Parent = plan,
	}, if need then nil else def.color, isSelected)
	ScreenUtil.line({
		Text = def.name,
		TextSize = 25,
		TextColor3 = if need then Kit.colors.muted elseif isSelected then Kit.colors.white else def.color,
		Position = UDim2.fromOffset(6, 5),
		Size = UDim2.new(1, -12, 0, 32),
		Parent = tile,
	})
	if need then
		Icons.create("lock", 38, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 70),
			Parent = tile,
		}, Kit.colors.muted)
	else
		Icons.row(
			{ Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 34), Parent = tile },
			"star",
			28,
			{
				Text = tostring(Progress.winStars(selected.mapId, difficultyId)),
				FontFace = Kit.fontBold,
				TextSize = 28,
			}
		)
		if def.luckyTickets > 0 then
			Icons.row(
				{ Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 30), Parent = tile },
				"ticket",
				28,
				{ Text = `+{def.luckyTickets}`, FontFace = Kit.fontBold, TextSize = 24 }
			)
		end
	end
	ScreenUtil.tap(tile, function()
		if need then
			Toast.show(need, Kit.colors.red)
			return
		end
		selected.difficultyId = difficultyId
		view.render()
	end)
end

-- What makes this map this map, in one line: gates, room for heroes and the coins you start with.
local function facts(mapId: string)
	local def = Maps.defs[mapId]
	local row = ScreenUtil.box({
		Name = "Facts",
		Position = UDim2.fromOffset(PAD, 228),
		Size = UDim2.fromOffset(INNER, 36),
		Parent = plan,
	})
	local gates = #def.paths
	for i, fact in
		{
			{ "leave", `{gates} gate{if gates == 1 then "" else "s"}` },
			{ "flag", `{#def.slots} spots` },
			{ "coin", tostring(def.startCoins) },
		}
	do
		local cell = ScreenUtil.box({
			Position = UDim2.fromScale((i - 1) / 3, 0),
			Size = UDim2.new(1 / 3, -6, 1, 0),
			BackgroundColor3 = Kit.colors.paperDark,
			BackgroundTransparency = 0.45,
			Parent = row,
		})
		Kit.corner(4).Parent = cell
		Icons.row(
			{ Size = UDim2.fromScale(1, 1), Parent = cell },
			fact[1],
			26,
			{ Text = fact[2], FontFace = Kit.fontBold, TextSize = 23 }
		)
	end
end

-- What changes on this difficulty, in the place of the description: a name and one sentence.
local function ruleCard(rule, color: Color3)
	local card = ScreenUtil.card({
		Name = "Rule",
		Position = UDim2.fromOffset(PAD, 178),
		Size = UDim2.fromOffset(INNER, 88),
		Parent = plan,
	}, color, true)
	Icons.create(RunInfo.ruleIcon(rule.id), 44, { Position = UDim2.fromOffset(8, 22), Parent = card })
	ScreenUtil.line({
		Text = rule.name,
		TextSize = 25,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(60, 3),
		Size = UDim2.new(1, -68, 0, 28),
		Parent = card,
	})
	local sentence = Kit.label({
		Text = rule.text or "",
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(60, 32),
		Size = UDim2.new(1, -68, 0, 53),
		Parent = card,
	})
	Kit.make("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 14, Parent = sentence })
end

local function renderPlan()
	local id = if selected.endless then endlessMap() else selected.mapId
	local def = Maps.defs[id]
	drawPortrait()
	portrait.Visible = true
	ScreenUtil.line({
		Text = if selected.endless then "Endless" else def.name,
		FontFace = Kit.fontTitle,
		TextSize = 62,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(PAD, 114),
		Size = UDim2.fromOffset(INNER, 70),
		Parent = plan,
	})
	local rule = if selected.endless then nil else RunInfo.rule(id, selected.difficultyId)
	if rule then
		ruleCard(rule, Difficulties.defs[selected.difficultyId].color)
	else
		text({
			Text = if selected.endless then `This week: {def.name}. Hold as long as you can.` else def.blurb,
			TextSize = 21,
			TextColor3 = Kit.colors.muted,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(PAD, 178),
			Size = UDim2.fromOffset(INNER, 46),
		})
		facts(id)
	end
	if selected.endless then
		local profile = Store.get("profile")
		text({
			Text = `Your best: wave {profile and profile.stats.bestEndless or 0}`,
			FontFace = Kit.fontBold,
			TextSize = 28,
			Position = UDim2.fromOffset(PAD, 278),
			Size = UDim2.fromOffset(INNER, 36),
		})
		text({
			Text = "The highest wave counts on the weekly board.",
			TextSize = 21,
			TextColor3 = Kit.colors.muted,
			Position = UDim2.fromOffset(PAD, 316),
			Size = UDim2.fromOffset(INNER, 56),
		})
	else
		for i, difficultyId in Difficulties.ORDER do
			difficultyTile(i, difficultyId)
		end
	end

	local need = blocked()
	local march: Kit.Props = {
		Name = "March",
		Text = "MARCH",
		TextSize = 60,
		Position = UDim2.fromOffset(PAD, 390),
		Size = UDim2.fromOffset(INNER, 106),
		Parent = plan,
	}
	if need then
		march.Text, march.TextSize = need, 28
		Kit.setButton(Kit.button(march), nil, Kit.colors.gray, false)
	else
		ScreenUtil.fireButton(march, function()
			start(true)
		end)
	end
	Kit.button({
		Name = "Friends",
		Text = "WITH FRIENDS",
		Color = Kit.colors.paperDark,
		TextSize = 31,
		Position = UDim2.fromOffset(PAD, 508),
		Size = UDim2.fromOffset(INNER, 86),
		Parent = plan,
	}, function()
		gathering = true
		view.render()
	end)
end

local function partyRow(list: Instance, order: number, party)
	local row = ScreenUtil.card(
		{ Size = UDim2.new(1, -16, 0, 98), LayoutOrder = order, Parent = list },
		MapArt.COLORS[party.mapId]
	)
	local def = Maps.get(party.mapId)
	local difficulty = Difficulties.defs[party.difficultyId]
	local mode = if party.mode == "endless" then "Endless" else (difficulty and difficulty.name or "")
	local state = if party.state == "running" then `wave {party.wave or 0}` else "waiting"
	for i, line in
		{
			party.leaderName .. (if party.privacy == "friends" then " (friends)" else ""),
			`{def and def.name or "?"}, {mode}`,
			`{#party.members}/{Balance.MAX_PLAYERS_PER_RUN} players, {state}`,
		}
	do
		Kit.label({
			Text = line,
			TextSize = if i == 1 then 23 else 20,
			TextColor3 = if i == 1 then Kit.colors.text else Kit.colors.muted,
			FontFace = if i == 1 then Kit.fontBold else Kit.font,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(12, 6 + (i - 1) * 28),
			Size = UDim2.new(1, -124, 0, 28),
			Parent = row,
		})
	end
	Kit.button({
		Text = "JOIN",
		Color = Kit.colors.green,
		Size = UDim2.fromOffset(96, 86),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Parent = row,
	}, function()
		HeroPick.open(function()
			if ScreenUtil.request("joinParty", { partyId = party.id }) then
				ScreenUtil.close()
			end
		end)
	end)
end

local function renderParties()
	portrait.Visible = false
	Kit.button({
		Name = "Back",
		Text = "BACK",
		Color = Kit.colors.paperDark,
		TextSize = 26,
		Position = UDim2.fromOffset(PAD, 6),
		Size = UDim2.fromOffset(130, 86),
		Parent = plan,
	}, function()
		gathering = false
		view.render()
	end)
	local need = blocked()
	local place = if selected.endless
		then "Endless"
		else `{Maps.defs[selected.mapId].name}, {Difficulties.defs[selected.difficultyId].name}`
	ScreenUtil.line({
		Text = if need then need else place,
		TextSize = 25,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(PAD, 100),
		Size = UDim2.fromOffset(INNER, 32),
		Parent = plan,
	})
	for i, choice in { { false, "Open to all" }, { true, "Friends only" } } do
		local isSelected = friendsOnly == choice[1]
		Kit.button({
			Name = if choice[1] then "FriendsOnly" else "OpenToAll",
			Text = choice[2],
			Color = if isSelected then Kit.colors.blue else Kit.colors.paperDark,
			TextColor3 = if isSelected then Kit.colors.white else Kit.colors.muted,
			TextSize = 23,
			Position = UDim2.fromOffset(PAD + (i - 1) * (INNER / 2 + 4), 138),
			Size = UDim2.fromOffset(INNER / 2 - 4, 86),
			Parent = plan,
		}, function()
			friendsOnly = choice[1]
			view.render()
		end)
	end
	local create = Kit.button({
		Name = "Create",
		Text = "CREATE PARTY",
		Color = Kit.colors.orange,
		TextSize = 32,
		Position = UDim2.fromOffset(PAD, 234),
		Size = UDim2.fromOffset(INNER, 92),
		Parent = plan,
	}, function()
		start(false)
	end)
	Kit.setButton(create, nil, nil, need == nil)

	text({
		Text = "Join a party",
		FontFace = Kit.fontBold,
		TextSize = 24,
		TextColor3 = Kit.colors.gold,
		Position = UDim2.fromOffset(PAD, 338),
		Size = UDim2.fromOffset(INNER, 30),
	})
	local list = Kit.scroll({
		Position = UDim2.fromOffset(PAD, 372),
		Size = UDim2.new(0, INNER + 8, 1, -380),
		Parent = plan,
	})
	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }
	)
	local lobby = Store.get("lobby")
	local mine = Players.LocalPlayer.UserId
	local count = 0
	for _, party in lobby and lobby.parties or {} do
		local open = party.state == "forming" or party.state == "running"
		local isMine = party.id == lobby.myParty or party.leader == mine
		if open and not isMine and #party.members < Balance.MAX_PLAYERS_PER_RUN then
			count += 1
			partyRow(list, count, party)
		end
	end
	if count == 0 then
		Kit.label({
			Text = "No parties in this server yet. Create one and others can join you.",
			TextSize = 22,
			TextColor3 = Kit.colors.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -16, 0, 90),
			Parent = list,
		})
	end
end

local function select(id: string)
	selected.endless = id == WorldMap.ENDLESS
	if not selected.endless then
		if id ~= selected.mapId then
			selected.difficultyId = Difficulties.ORDER[1]
		end
		selected.mapId = id
	end
	view.render()
end

function PlayScreen.start()
	view = ScreenUtil.stage("Play", nil, Kit.colors.orange)
	map = WorldMap.create(view.root, view.bleed, PANEL, select)
	-- Reaches past the safe area, so the map never shows as a strip beside the panel.
	local side = Scene.gradient({
		Name = "PlanBack",
		Active = true,
		Position = UDim2.new(1, -PANEL, 0, -150),
		Size = UDim2.new(0, PANEL + 250, 1, 300),
		ZIndex = 2,
		Parent = view.root,
	}, { Kit.colors.paper, Kit.colors.ink }, { 0.04, 0 })
	Scene.gradient(
		{ Size = UDim2.new(0, 2, 1, 0), Parent = side },
		{ Kit.colors.edge, Kit.colors.gold, Kit.colors.edge }
	)
	local panel = ScreenUtil.box({
		Name = "Plan",
		Position = UDim2.new(1, -PANEL, 0, 0),
		Size = UDim2.new(0, PANEL, 1, 0),
		ZIndex = 3,
		Parent = view.root,
	})
	portrait = ScreenUtil.box({
		Name = "Portrait",
		Position = UDim2.fromOffset(2, 0),
		Size = UDim2.new(1, -2, 0, 184),
		ClipsDescendants = true,
		Parent = panel,
	})
	plan = ScreenUtil.box({ Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = panel })

	view.start(function()
		map.render(Store.get("profile"), if selected.endless then WorldMap.ENDLESS else selected.mapId)
		Kit.clear(plan)
		if gathering then
			renderParties()
		else
			renderPlan()
		end
	end, function()
		map.open()
		selected.mapId = Progress.furthestMap(wins())
		selected.difficultyId = Difficulties.ORDER[1]
		gathering = false
		-- The Endless screen sends the player here with its mode already chosen.
		selected.endless = Store.get("playEndless") == true
		Store.set("playEndless", nil)
		-- The finale sends the player here with a battle already chosen.
		local preset = Store.get("playPreset")
		Store.set("playPreset", nil)
		if preset and Maps.get(preset.mapId) and Difficulties.defs[preset.difficultyId] then
			selected.mapId, selected.difficultyId = preset.mapId, preset.difficultyId
			selected.endless = false
		end
	end)
	Store.observe("lobby", function()
		view.render()
	end)
end

return PlayScreen
