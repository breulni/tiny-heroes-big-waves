-- Daily reward (7 day cycle) and the quest of the day.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Icons = require(script.Parent.Icons)
local Daily = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config").Daily)

local DailyScreen = {}

local root, gui, panel, content

local function claim(action)
	local ok, result = Api.request(action)
	if ok then
		Sound.play("reward")
		Toast.show(
			if type(result) == "table" and result.stars then `+{result.stars} stars!` else "Claimed!",
			Kit.colors.green
		)
	else
		Sound.play("error")
		Toast.show(tostring(result), Kit.colors.red)
	end
end

local function dayCard(i, today, canClaim)
	local isToday = i == today
	local done = i < today or (isToday and not canClaim)
	local frame = Kit.make("Frame", {
		BackgroundColor3 = if isToday then Kit.colors.gold else Kit.colors.paperDark,
		Position = UDim2.fromOffset((i - 1) * 144, 6),
		Size = UDim2.fromOffset(134, 180),
		Parent = content,
	}, { Kit.corner(16), Kit.stroke(nil, if isToday then 6 else 2) })
	Kit.label({
		Text = `Day {i}`,
		FontFace = Kit.fontBold,
		TextSize = 24,
		Position = UDim2.fromOffset(0, 10),
		Parent = frame,
	})
	Icons.create("star", if isToday then 62 else 54, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 72),
		Parent = frame,
	})
	Kit.label({
		Text = tostring(Daily.REWARDS[i]),
		FontFace = Kit.fontBold,
		TextSize = 36,
		Position = UDim2.fromOffset(0, 100),
		Size = UDim2.new(1, 0, 0, 40),
		Parent = frame,
	})
	local status = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 1, -38),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = frame,
	})
	if done then
		Icons.row(
			{ Size = UDim2.fromScale(1, 1), Parent = status },
			"check",
			24,
			{ Text = "Claimed", TextSize = 20 }
		)
	elseif isToday then
		Kit.label({ Text = "Today", TextSize = 20, Parent = status })
	end
end

local function render()
	Kit.clear(content)
	local profile = Store.get("profile")
	if not profile then
		Kit.label({ Text = "Loading...", Parent = content })
		return
	end
	local daily = profile.daily
	for i = 1, #Daily.REWARDS do
		dayCard(i, daily.day, daily.canClaim)
	end
	local button = Kit.button({
		Text = "Claim reward",
		Color = Kit.colors.green,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.fromOffset(300, 86),
		Parent = content,
	}, function()
		claim("claimDaily")
	end)
	if not daily.canClaim then
		Kit.setButton(button, "Come back tomorrow", Kit.colors.gray, false)
	end

	local quest = profile.quest
	local box = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		Position = UDim2.fromOffset(0, 296),
		Size = UDim2.new(1, 0, 0, 140),
		Parent = content,
	}, { Kit.corner(16), Kit.stroke(nil, 2) })
	Kit.label({
		Text = `Daily quest: {quest.text}`,
		FontFace = Kit.fontBold,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -300, 0, 40),
		Parent = box,
	})
	Kit.label({
		Text = "Reward:",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 52),
		Size = UDim2.fromOffset(92, 28),
		Parent = box,
	})
	Icons.row(
		{ Position = UDim2.fromOffset(112, 52), Size = UDim2.fromOffset(160, 28), Parent = box },
		"star",
		28,
		{ Text = tostring(quest.stars), FontFace = Kit.fontBold, TextSize = 22 },
		Enum.HorizontalAlignment.Left
	)
	local _, set = Kit.bar(
		{ Position = UDim2.fromOffset(20, 92), Size = UDim2.new(1, -300, 0, 32), Parent = box },
		Kit.colors.blue
	)
	set(quest.progress / math.max(quest.goal, 1), `{math.min(quest.progress, quest.goal)} / {quest.goal}`)
	local questButton = Kit.button({
		Text = "Claim",
		Color = Kit.colors.green,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -20, 0.5, 0),
		Size = UDim2.fromOffset(230, 86),
		Parent = box,
	}, function()
		claim("claimQuest")
	end)
	if quest.claimed then
		Kit.setButton(questButton, "Claimed", Kit.colors.gray, false)
		Icons.onButton(questButton, "check", 30)
	elseif quest.progress < quest.goal then
		Kit.setButton(questButton, "In progress", Kit.colors.gray, false)
	end
end

local function update()
	local open = Store.get("screen") == "Daily" and Store.get("run") == nil
	if open == gui.Enabled then
		return
	end
	if open then
		render()
		Kit.popIn(panel)
	end
	gui.Enabled = open
end

function DailyScreen.start()
	root, gui = Kit.screen("Daily", 10)
	gui.Enabled = false
	Kit.backdrop({ Parent = root })
	content, panel = Kit.panel(root, "Daily Rewards", Vector2.new(1038, 520), function()
		Store.set("screen", nil)
	end, Kit.colors.green)

	Store.observe("screen", update)
	Store.observe("run", update)
	Store.observe("profile", function()
		if gui.Enabled then
			render()
		end
	end)
end

return DailyScreen
