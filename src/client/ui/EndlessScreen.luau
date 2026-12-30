-- Endless mode: this week's map, the weekly leaderboard and a way into a run.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local MapArt = require(script.Parent.MapArt)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)

local EndlessScreen = {}

local LEFT = 440
local REFRESH = 30
local MEDALS = { Kit.colors.gold, Color3.fromRGB(196, 206, 224), Color3.fromRGB(206, 130, 76) }

local view, left, list
local board
local lastFetch = -math.huge
local loading = false

local function rankRow(order: number, entry, mine: boolean)
	local medal = MEDALS[entry.rank]
	local row = ScreenUtil.card(
		{ LayoutOrder = order, Size = UDim2.new(1, -18, 0, 54), Parent = list },
		if mine then Kit.colors.crystal else medal,
		mine
	)
	local function cell(text: string, x: UDim2, size: UDim2, align, color)
		Kit.label({
			Text = text,
			FontFace = Kit.fontBold,
			TextSize = 25,
			TextColor3 = color or Kit.colors.text,
			TextXAlignment = align,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = x,
			Size = size,
			Parent = row,
		})
	end
	cell(
		tostring(entry.rank),
		UDim2.new(),
		UDim2.new(0, 64, 1, 0),
		Enum.TextXAlignment.Center,
		medal or Kit.colors.muted
	)
	cell(entry.name, UDim2.fromOffset(74, 0), UDim2.new(1, -230, 1, 0), Enum.TextXAlignment.Left)
	cell(
		`Wave {entry.score}`,
		UDim2.new(1, -156, 0, 0),
		UDim2.new(0, 140, 1, 0),
		Enum.TextXAlignment.Right,
		Kit.colors.gold
	)
end

local function renderBoard()
	Kit.clear(list)
	local message
	if not board then
		message = if loading then "Loading..." else "The leaderboard is not available right now."
	elseif #board.entries == 0 then
		message = "Nobody has written their name yet this week. Be the first!"
	end
	if message then
		Kit.label({
			Text = message,
			TextSize = 25,
			TextColor3 = Kit.colors.muted,
			Size = UDim2.new(1, -18, 0, 160),
			Parent = list,
		})
		return
	end
	local me = Players.LocalPlayer
	for i, entry in board.entries do
		rankRow(i, entry, entry.name == me.Name or entry.name == me.DisplayName)
	end
end

local function render()
	renderBoard()
	Kit.clear(left)
	local profile, lobby = Store.get("profile"), Store.get("lobby")
	local mapId = lobby and Maps.get(lobby.endlessMap) and lobby.endlessMap
	if mapId then
		Scene.image("glow", {
			Position = UDim2.fromOffset(LEFT / 2, 120),
			Size = UDim2.fromOffset(700, 400),
			ImageColor3 = MapArt.COLORS[mapId],
			ImageTransparency = 0.4,
			Parent = left,
		})
		MapArt.create({ Position = UDim2.fromOffset(LEFT / 2, 206), Parent = left }, mapId, 198)
	end
	local function line(y: number, height: number, text: string, size: number, color: Color3?, font: Font?)
		ScreenUtil.line({
			Text = text,
			TextSize = size,
			TextColor3 = color,
			FontFace = font or Kit.fontBold,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, height),
			ZIndex = 2,
			Parent = left,
		})
	end
	line(210, 30, "This week", 23, Kit.colors.gold)
	line(236, 58, if mapId then Maps.defs[mapId].name else "Loading...", 52, Kit.colors.text, Kit.fontTitle)
	line(296, 30, "One map, no last wave. Your highest counts.", 22, Kit.colors.muted, Kit.font)

	local mine = board and board.mine
	local score = if type(mine) == "table" then mine.score else mine
	local rank = type(mine) == "table" and mine.rank
	local best = `Best ever: wave {profile and profile.stats.bestEndless or 0}`
	if score then
		best ..= `   This week: {score}` .. (if rank then ` (#{rank})` else "")
	end
	line(334, 36, best, 26)

	local open = profile and Progress.isEndlessUnlocked(profile.wins)
	local play = Kit.button({
		Name = "Enter",
		Text = "ENTER THE RIFT",
		Color = Kit.colors.orange,
		TextSize = 40,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -8),
		Size = UDim2.new(1, 0, 0, 108),
		Parent = left,
	}, function()
		Store.set("playEndless", true)
		ScreenUtil.go("Play")
	end)
	if not open then
		play.TextSize = 25
		Kit.setButton(play, Progress.endlessRequirement(), Kit.colors.gray, false)
	end
end

local function refresh()
	if loading or os.clock() - lastFetch < REFRESH then
		return
	end
	lastFetch = os.clock()
	loading = true
	task.spawn(function()
		local ok, result = Api.request("endlessBoard")
		loading = false
		if ok and type(result) == "table" then
			board = result
			board.entries = board.entries or {}
		else
			Toast.show(tostring(result), Kit.colors.red)
		end
		view.render()
	end)
end

function EndlessScreen.start()
	view = ScreenUtil.stage("Endless", "Endless", Kit.colors.red)
	left = ScreenUtil.box({ Name = "Week", Size = UDim2.new(0, LEFT, 1, 0), Parent = view.content })
	local frame = ScreenUtil.card({
		Name = "Board",
		Position = UDim2.fromOffset(LEFT + 30, 4),
		Size = UDim2.new(1, -LEFT - 30, 1, -12),
		Parent = view.content,
	}, Kit.colors.edge)
	Kit.title({
		Text = "Longest stands of the week",
		TextSize = 30,
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 44),
		Parent = frame,
	})
	Scene.rule({ Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -40, 0, 2), Parent = frame })
	list = Kit.scroll({
		Name = "List",
		Position = UDim2.fromOffset(12, 66),
		Size = UDim2.new(1, -20, 1, -76),
		Parent = frame,
	})

	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }
	)
	Kit.padding(3).Parent = list
	view.start(render, refresh)
	Store.observe("lobby", function()
		view.render()
	end)
end

return EndlessScreen
