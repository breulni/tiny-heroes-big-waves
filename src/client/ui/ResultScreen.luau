-- Victory or defeat: rewards, stats and the choice between another run and the lobby.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Difficulties = require(Shared.config.Difficulties)
local Maps = require(Shared.config.Maps)
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Icons = require(script.Parent.Icons)

local ResultScreen = {}

local COUNT_TIME = 1.1
local COUNT_DELAY = 0.35

local localId
local root, gui
local shown
local leader, leaderName
local again, waiting

local function request(action)
	local ok, message = Api.request(action)
	if not ok then
		Toast.show(tostring(message), Kit.colors.red)
	end
	return ok
end

local function refreshLeader()
	if not again or not again.Parent then
		return
	end
	local isLeader = leader == localId
	again.Visible = isLeader
	waiting.Visible = not isLeader
	waiting.Text = `Waiting for {leaderName or "the leader"} to play again`
end

-- Pops the pieces in one after another while the stars count up. Setting `skip` shows everything at once.
local function playMoment(result, label, amount, pieces, sequence)
	local function show(value)
		label.Text = `+{value}`
	end
	if GuiService.ReducedMotionEnabled then
		show(amount)
		return
	end
	show(0)
	for _, piece in pieces do
		piece.gui.Visible = false
	end
	task.spawn(function()
		local started = os.clock()
		local last = pieces[#pieces]
		local finish = math.max(COUNT_DELAY + COUNT_TIME, if last then last.at else 0)
		local elapsed = 0
		while elapsed < finish and not sequence.skip and shown == result and label.Parent do
			elapsed = os.clock() - started
			show(math.floor(amount * math.clamp((elapsed - COUNT_DELAY) / COUNT_TIME, 0, 1) + 0.5))
			for _, piece in pieces do
				if not piece.gui.Visible and elapsed >= piece.at then
					piece.gui.Visible = true
					Kit.bump(piece.gui)
				end
			end
			task.wait()
		end
		if shown ~= result or not label.Parent then
			return
		end
		show(amount)
		for _, piece in pieces do
			piece.gui.Visible = true
		end
		Kit.bump(label.Parent, 1.25)
	end)
end

local function text(parent, y, height, size, value, color)
	return Kit.label({
		Text = value,
		TextSize = size,
		TextColor3 = color,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, height),
		Parent = parent,
	})
end

local function statBox(parent, index, name, value)
	local box = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		Position = UDim2.fromOffset((index - 1) * 204, 264),
		Size = UDim2.fromOffset(192, 90),
		Parent = parent,
	}, { Kit.corner(14), Kit.stroke(nil, 3) })
	text(box, 8, 44, 32, tostring(math.floor(value or 0))).FontFace = Kit.fontBold
	text(box, 54, 26, 17, name)
	return box
end

local function build(result)
	Kit.clear(root)
	local won = result.won
	local backdrop = Kit.backdrop({ BackgroundTransparency = 0.35, ZIndex = 0, Parent = root })
	if won then
		Kit.rays(root, Kit.colors.gold, 1200).ZIndex = 1
	end
	local content, panel =
		Kit.panel(root, "", Vector2.new(640, 560), nil, if won then Kit.colors.green else Kit.colors.red)
	panel.ZIndex = 2
	local sequence = { skip = false }
	backdrop.Activated:Connect(function()
		sequence.skip = true
	end)
	panel.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			sequence.skip = true
		end
	end)
	local title = panel:FindFirstChild("Title")
	title.Text = if won then "Victory!" else "Defeat"
	title.Size = UDim2.new(1, 0, 0, 64)
	title.Position = UDim2.fromOffset(0, 4)
	title.TextSize = 46
	title.TextXAlignment = Enum.TextXAlignment.Center

	local map = Maps.get(result.mapId)
	local difficulty = Difficulties.defs[result.difficultyId]
	local mode = if result.mode == "endless" then "Endless" else difficulty and difficulty.name or ""
	text(content, 0, 30, 24, `{map and map.name or ""}  •  {mode}`)
	local waves = if result.totalWaves
		then `Waves reached: {result.wave}/{result.totalWaves}`
		else `Waves reached: {result.wave}`
	text(content, 32, 28, 21, waves)

	local _, stars = Icons.row(
		{ Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 70), Parent = content },
		"star",
		66,
		{ Text = "", FontFace = Kit.fontBold, TextSize = 56, TextColor3 = Kit.colors.orange }
	)

	local extras = {}
	if (result.luckyTickets or 0) > 0 then
		table.insert(
			extras,
			`+{result.luckyTickets} Lucky Ticket{if result.luckyTickets > 1 then "s" else ""}`
		)
	end
	if result.newBest then
		table.insert(extras, "New best!")
	end
	local extra = text(content, 138, 30, 23, table.concat(extras, "    "), Kit.colors.purple)
	local unlocked = text(
		content,
		172,
		80,
		22,
		if result.unlocked then `Unlocked: {result.unlocked}` else "",
		Kit.colors.blue
	)

	local stats = result.stats or {}
	local pieces = {
		{ at = 0.6, gui = statBox(content, 1, "Monsters beaten", stats.kills) },
		{ at = 0.8, gui = statBox(content, 2, "Damage dealt", stats.damage) },
		{ at = 1, gui = statBox(content, 3, "Heroes placed", stats.placed) },
		{ at = 1.4, gui = extra },
		{ at = 1.6, gui = unlocked },
	}
	playMoment(result, stars, result.stars or 0, pieces, sequence)

	again = Kit.button({
		Name = "Again",
		Text = "Play again",
		Color = Kit.colors.green,
		TextSize = 30,
		Position = UDim2.fromOffset(0, 388),
		Size = UDim2.fromOffset(290, 86),
		Parent = content,
	}, function()
		request("again")
	end)
	Icons.onButton(again, "play", 36)
	waiting = text(content, 388, 86, 20, "")
	waiting.Size = UDim2.fromOffset(290, 86)
	Kit.button({
		Name = "Lobby",
		Text = "Lobby",
		TextSize = 30,
		Position = UDim2.fromOffset(310, 388),
		Size = UDim2.fromOffset(290, 86),
		Parent = content,
	}, function()
		if request("leaveRun") then
			Store.set("result", nil)
		end
	end)
	refreshLeader()
	Kit.popIn(panel)
end

local function onResult(result)
	if result == shown then
		return
	end
	shown = result
	gui.Enabled = result ~= nil
	if result then
		Store.set("selection", nil)
		build(result)
	else
		Kit.clear(root)
	end
end

function ResultScreen.start()
	localId = Players.LocalPlayer.UserId
	root, gui = Kit.screen("ResultScreen", 10)
	gui.Enabled = false
	Store.observe("run", function(run)
		-- Keep the last leader: the result can outlive the run table.
		if not run then
			return
		end
		leader = run.leader
		for _, player in run.players do
			if player.userId == leader then
				leaderName = player.name
			end
		end
		refreshLeader()
	end)
	Store.observe("result", onResult)
end

return ResultScreen
