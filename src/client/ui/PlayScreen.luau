-- Choose a map and difficulty, play solo, open a party or join one in this server.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Difficulties = require(Shared.config.Difficulties)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Icons = require(script.Parent.Icons)

local PlayScreen = {}

local selected = { mapId = "SunnyVillage", difficultyId = "Normal", endless = false }
local friendsOnly = false
local view, choices, parties

local function wins()
	local profile = Store.get("profile")
	return profile and profile.wins
end

local function choice(props: Kit.Props, isSelected: boolean, locked: boolean, onClick): TextButton
	props.Text = ""
	props.Color = if locked
		then Kit.colors.gray
		elseif isSelected then Kit.colors.gold
		else Kit.colors.paperDark
	props.Parent = choices
	local button = Kit.button(props, onClick)
	if locked then
		Icons.create("lock", 38, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -14, 0, 14),
			ZIndex = 3,
			Parent = button,
		})
	end
	if isSelected then
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = 6
		end
	end
	return button
end

local function line(parent: Instance, text: string, y: number, height: number, size: number, bold: boolean?)
	Kit.label({
		Text = text,
		TextSize = size,
		FontFace = if bold then Kit.fontBold else Kit.font,
		Position = UDim2.fromOffset(8, y),
		Size = UDim2.new(1, -16, 0, height),
		Parent = parent,
	})
end

local function start(solo: boolean)
	local lobby = Store.get("lobby")
	local mapId, difficultyId = selected.mapId, selected.difficultyId
	if selected.endless then
		mapId, difficultyId = lobby and lobby.endlessMap or Maps.ORDER[1], Difficulties.ORDER[1]
	end
	local ok = ScreenUtil.request("createParty", {
		mapId = mapId,
		difficultyId = difficultyId,
		mode = if selected.endless then "endless" else "story",
		privacy = if friendsOnly and not solo then "friends" else "open",
		solo = solo,
	})
	if ok then
		ScreenUtil.close()
	end
end

local function renderChoices()
	Kit.clear(choices)
	local won = wins()
	local endlessOpen = Progress.isEndlessUnlocked(won)
	selected.endless = selected.endless and endlessOpen

	for i, mapId in Maps.ORDER do
		local map = Maps.defs[mapId]
		local need = Progress.requirement(won, mapId, Difficulties.ORDER[1])
		local card = choice(
			{
				Name = mapId,
				Size = UDim2.fromOffset(220, 180),
				Position = UDim2.fromOffset((i - 1) * 232, 0),
			},
			not selected.endless and selected.mapId == mapId,
			need ~= nil,
			function()
				if need then
					require(script.Parent.Toast).show(need, Kit.colors.red)
					return
				end
				selected.mapId, selected.difficultyId, selected.endless = mapId, Difficulties.ORDER[1], false
				view.render()
			end
		)
		line(card, map.name, 8, 48, 25, true)
		line(card, map.blurb, 58, 58, 18)
		line(card, if need then `LOCKED\n{need}` else "Open", 118, 60, 18, true)
	end

	for i, difficultyId in Difficulties.ORDER do
		local def = Difficulties.defs[difficultyId]
		local need = Progress.requirement(won, selected.mapId, difficultyId)
		local isSelected = not selected.endless and selected.difficultyId == difficultyId
		local chip = choice(
			{
				Name = difficultyId,
				Size = UDim2.fromOffset(220, 92),
				Position = UDim2.fromOffset((i - 1) * 232, 192),
			},
			isSelected,
			need ~= nil,
			function()
				if need then
					require(script.Parent.Toast).show(need, Kit.colors.red)
					return
				end
				selected.difficultyId, selected.endless = difficultyId, false
				view.render()
			end
		)
		if not isSelected and not need then
			chip.BackgroundColor3 = def.color
		end
		local reward = `{def.stars} stars`
		if def.luckyTickets > 0 then
			reward ..= ` + {def.luckyTickets} ticket{if def.luckyTickets > 1 then "s" else ""}`
		end
		line(chip, def.name, 6, 32, 26, true)
		line(chip, reward, 38, 24, 19)
		line(chip, if need then "Locked" else "for winning", 62, 24, 18)
	end

	local lobby = Store.get("lobby")
	local endlessMap = lobby and Maps.get(lobby.endlessMap)
	local endless = choice(
		{
			Name = "Endless",
			Size = UDim2.fromOffset(684, 86),
			Position = UDim2.fromOffset(0, 296),
		},
		selected.endless,
		not endlessOpen,
		function()
			if not endlessOpen then
				require(script.Parent.Toast).show(Progress.endlessRequirement(), Kit.colors.red)
				return
			end
			selected.endless = true
			view.render()
		end
	)
	line(endless, if endlessMap then `Endless - this week: {endlessMap.name}` else "Endless", 6, 36, 26, true)
	line(
		endless,
		if endlessOpen
			then "Waves keep growing. Climb the weekly leaderboard."
			else `LOCKED - {Progress.endlessRequirement()}`,
		44,
		26,
		18
	)

	Kit.button({
		Name = "Privacy",
		Text = if friendsOnly then "Party:\nFriends only" else "Party:\nOpen to all",
		Color = Kit.colors.purple,
		TextSize = 22,
		Size = UDim2.fromOffset(220, 84),
		Position = UDim2.fromOffset(0, 400),
		Parent = choices,
	}, function()
		friendsOnly = not friendsOnly
		view.render()
	end)
	local solo = Kit.button({
		Name = "Solo",
		Text = "Play solo",
		Color = Kit.colors.green,
		TextSize = 30,
		Size = UDim2.fromOffset(220, 84),
		Position = UDim2.fromOffset(232, 400),
		Parent = choices,
	}, function()
		start(true)
	end)
	Icons.onButton(solo, "play", 36)
	Kit.button({
		Name = "Create",
		Text = "Create party",
		Color = Kit.colors.blue,
		TextSize = 28,
		Size = UDim2.fromOffset(220, 84),
		Position = UDim2.fromOffset(464, 400),
		Parent = choices,
	}, function()
		start(false)
	end)
end

local function renderParties()
	Kit.clear(parties)
	local lobby = Store.get("lobby")
	local mine = Players.LocalPlayer.UserId
	local count = 0
	for _, party in lobby and lobby.parties or {} do
		local isMine = party.id == lobby.myParty or party.leader == mine
		if isMine or #party.members >= Balance.MAX_PLAYERS_PER_RUN then
			continue
		end
		if party.state ~= "forming" and party.state ~= "running" then
			continue
		end
		count += 1
		local row =
			ScreenUtil.card({ Size = UDim2.new(1, -14, 0, 104), LayoutOrder = count, Parent = parties })
		local map = Maps.get(party.mapId)
		local difficulty = Difficulties.defs[party.difficultyId]
		local mode = if party.mode == "endless" then "Endless" else (difficulty and difficulty.name or "")
		local state = if party.state == "running" then `Wave {party.wave or 0}` else "Waiting"
		local texts = {
			party.leaderName .. (if party.privacy == "friends" then " (friends)" else ""),
			`{map and map.name or "?"} - {mode}`,
			`{#party.members}/{Balance.MAX_PLAYERS_PER_RUN} - {state}`,
		}
		for i, text in texts do
			Kit.label({
				Text = text,
				TextSize = 18,
				FontFace = if i == 1 then Kit.fontBold else Kit.font,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(10, 10 + (i - 1) * 29),
				Size = UDim2.new(1, -114, 0, 26),
				Parent = row,
			})
		end
		Kit.button({
			Text = "Join",
			Color = Kit.colors.green,
			Size = UDim2.fromOffset(90, 86),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Parent = row,
		}, function()
			if ScreenUtil.request("joinParty", { partyId = party.id }) then
				ScreenUtil.close()
			end
		end)
	end
	if count == 0 then
		Kit.label({
			Text = "No parties yet.\nCreate one and others can join you.",
			TextSize = 20,
			Size = UDim2.new(1, -14, 0, 120),
			Parent = parties,
		})
	end
end

function PlayScreen.start()
	view = ScreenUtil.modal("Play", "Play", Kit.colors.green)
	choices = ScreenUtil.box({ Size = UDim2.fromOffset(684, 500), Parent = view.content })
	Kit.label({
		Text = "Parties in this server",
		FontFace = Kit.fontBold,
		TextSize = 22,
		Position = UDim2.fromOffset(704, 0),
		Size = UDim2.fromOffset(316, 32),
		Parent = view.content,
	})
	parties = Kit.scroll({
		Position = UDim2.fromOffset(704, 40),
		Size = UDim2.fromOffset(316, 460),
		Parent = view.content,
	})
	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parties }
	)

	view.start(function()
		renderChoices()
		renderParties()
	end, function()
		selected.mapId = Progress.furthestMap(wins())
		selected.difficultyId = Difficulties.ORDER[1]
		-- The Endless screen sends the player here with its mode already chosen.
		selected.endless = Store.get("playEndless") == true
		Store.set("playEndless", nil)
	end)
	Store.observe("lobby", function()
		view.render()
	end)
end

return PlayScreen
