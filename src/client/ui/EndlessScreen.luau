-- Endless mode: this week's map, the weekly leaderboard and a way into a run.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Icons = require(script.Parent.Icons)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("config").Maps)
local Progress = require(Shared.Progress)

local EndlessScreen = {}

local REFRESH = 30

local root, gui, panel, mapLabel, bestLabel, lockLabel, list
local board
local lastFetch = -math.huge
local loading = false

local function line(order, rank, name, score, highlight)
	local frame = Kit.make("Frame", {
		BackgroundColor3 = if highlight then Kit.colors.gold else Kit.colors.paperDark,
		LayoutOrder = order,
		Size = UDim2.new(1, -14, 0, 44),
		Parent = list,
	}, { Kit.corner(10) })
	Kit.label({
		Text = `#{rank}`,
		FontFace = Kit.fontBold,
		TextSize = 22,
		Size = UDim2.new(0, 70, 1, 0),
		Parent = frame,
	})
	Kit.label({
		Text = name,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		Position = UDim2.fromOffset(76, 0),
		Size = UDim2.new(1, -226, 1, 0),
		Parent = frame,
	})
	Kit.label({
		Text = `Wave {score}`,
		TextSize = 22,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 140, 1, 0),
		Parent = frame,
	})
end

local function message(text)
	Kit.label({ Text = text, TextSize = 22, Size = UDim2.new(1, -14, 0, 80), Parent = list })
end

local function render()
	local profile = Store.get("profile")
	local lobby = Store.get("lobby")
	local map = lobby and Maps.get(lobby.endlessMap)
	mapLabel.Text = if map then `This week: {map.name}` else "This week's map is loading..."
	local mine = board and board.mine
	local weekScore = if type(mine) == "table" then mine.score else mine
	local text = `Your best ever: wave {profile and profile.stats.bestEndless or 0}`
	if weekScore then
		text ..= `\nThis week: wave {weekScore}`
		if type(mine) == "table" and mine.rank then
			text ..= ` (#{mine.rank})`
		end
	end
	bestLabel.Text = text
	local unlocked = profile and Progress.isEndlessUnlocked(profile.wins)
	lockLabel.Text = if unlocked then "" else `{Progress.endlessRequirement()} to unlock.`

	Kit.clear(list)
	if not board then
		message(if loading then "Loading..." else "The leaderboard is not available right now.")
	elseif #board.entries == 0 then
		message("No scores yet this week. Be the first!")
	else
		local me = game:GetService("Players").LocalPlayer
		for i, entry in board.entries do
			line(
				i,
				entry.rank,
				entry.name,
				entry.score,
				entry.name == me.Name or entry.name == me.DisplayName
			)
		end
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
		if gui.Enabled then
			render()
		end
	end)
end

local function update()
	local open = Store.get("screen") == "Endless" and Store.get("run") == nil
	if open == gui.Enabled then
		return
	end
	gui.Enabled = open
	if open then
		refresh()
		render()
		Kit.popIn(panel)
	end
end

function EndlessScreen.start()
	root, gui = Kit.screen("Endless", 10)
	gui.Enabled = false
	Kit.backdrop({ Parent = root })
	local content
	content, panel = Kit.panel(root, "Endless", Vector2.new(1040, 600), function()
		Store.set("screen", nil)
	end, Kit.colors.red)

	local function left(props)
		props.Parent = content
		props.TextXAlignment = Enum.TextXAlignment.Left
		return Kit.label(props)
	end
	mapLabel = left({ FontFace = Kit.fontBold, TextSize = 28, Size = UDim2.fromOffset(420, 70) })
	left({
		Text = "Waves never stop and keep getting stronger.\nThe run ends when your crystal breaks.\nEveryone plays the same map each week, and your highest wave counts.",
		TextSize = 22,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, 84),
		Size = UDim2.fromOffset(420, 160),
	})
	bestLabel = left({
		FontFace = Kit.fontBold,
		TextSize = 24,
		Position = UDim2.fromOffset(0, 260),
		Size = UDim2.fromOffset(420, 70),
	})
	lockLabel = left({
		TextSize = 20,
		TextColor3 = Kit.colors.red,
		Position = UDim2.fromOffset(0, 344),
		Size = UDim2.fromOffset(420, 56),
	})
	local play = Kit.button({
		Text = "Play",
		Color = Kit.colors.green,
		TextSize = 34,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(420, 90),
		Parent = content,
	}, function()
		Sound.play("click")
		Store.set("playEndless", true)
		Store.set("screen", "Play")
	end)
	Icons.onButton(play, "play", 40)

	Kit.label({
		Text = "This week's leaderboard",
		FontFace = Kit.fontBold,
		TextSize = 26,
		Position = UDim2.fromOffset(440, 0),
		Size = UDim2.new(1, -440, 0, 36),
		Parent = content,
	})
	list = Kit.scroll({
		Position = UDim2.fromOffset(440, 44),
		Size = UDim2.new(1, -440, 1, -44),
		Parent = content,
	})
	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }
	)

	Store.observe("screen", update)
	Store.observe("run", update)
	for _, key in { "profile", "lobby" } do
		Store.observe(key, function()
			if gui.Enabled then
				render()
			end
		end)
	end
end

return EndlessScreen
