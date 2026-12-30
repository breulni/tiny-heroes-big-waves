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

local ResultScreen = {}

local COUNT_TIME = 1.2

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

local function countUp(label, amount, result)
	local function show(value)
		label.Text = `★ +{value}`
	end
	if GuiService.ReducedMotionEnabled or amount <= 0 then
		show(amount)
		return
	end
	show(0)
	task.spawn(function()
		task.wait(0.4)
		local started = os.clock()
		local progress = 0
		while progress < 1 and shown == result and label.Parent do
			progress = math.min(1, (os.clock() - started) / COUNT_TIME)
			show(math.floor(amount * progress + 0.5))
			task.wait()
		end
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
	}, { Kit.corner(14) })
	text(box, 8, 44, 32, tostring(math.floor(value or 0))).FontFace = Kit.fontBold
	text(box, 54, 26, 17, name)
end

local function build(result)
	Kit.clear(root)
	local won = result.won
	Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.35,
		Active = true,
		Position = UDim2.fromScale(-0.5, -0.5),
		Size = UDim2.fromScale(2, 2),
		Parent = root,
	})
	local content, panel = Kit.panel(root, "", Vector2.new(640, 560))
	local title = panel:FindFirstChild("Title")
	title.Text = if won then "Victory!" else "Defeat"
	title.TextColor3 = if won then Kit.colors.green else Kit.colors.red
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

	local stars = text(content, 64, 70, 56, "", Kit.colors.orange)
	stars.FontFace = Kit.fontBold
	countUp(stars, result.stars or 0, result)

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
	text(content, 138, 30, 23, table.concat(extras, "    "), Kit.colors.purple)
	text(content, 172, 80, 22, if result.unlocked then `Unlocked: {result.unlocked}` else "", Kit.colors.blue)

	local stats = result.stats or {}
	statBox(content, 1, "Monsters beaten", stats.kills)
	statBox(content, 2, "Damage dealt", stats.damage)
	statBox(content, 3, "Heroes placed", stats.placed)

	again = Kit.button({
		Name = "Again",
		Text = "Play again",
		Color = Kit.colors.green,
		TextSize = 30,
		Position = UDim2.fromOffset(0, 388),
		Size = UDim2.fromOffset(290, 76),
		Parent = content,
	}, function()
		request("again")
	end)
	waiting = text(content, 388, 76, 20, "")
	waiting.Size = UDim2.fromOffset(290, 76)
	Kit.button({
		Name = "Lobby",
		Text = "Lobby",
		TextSize = 30,
		Position = UDim2.fromOffset(310, 388),
		Size = UDim2.fromOffset(290, 76),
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
