-- Daily reward (7 day cycle) and the quest of the day.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Daily = require(Shared.config.Daily)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)

local DailyScreen = {}

local view

local function claim(action: string)
	local ok, result = ScreenUtil.request(action)
	if ok then
		Sound.play("reward")
		Toast.show(
			if type(result) == "table" and result.stars then `+{result.stars} stars!` else "Claimed!",
			Kit.colors.green
		)
	end
end

local function dayCard(i: number, today: number, canClaim: boolean)
	local isToday = i == today
	local done = i < today or (isToday and not canClaim)
	local days = #Daily.REWARDS
	local ready = isToday and canClaim
	local card = ScreenUtil.card({
		Name = "Day" .. i,
		Position = UDim2.new((i - 1) / days, (i - 1) * 1.5, 0, if ready then 0 else 12),
		Size = UDim2.new(1 / days, -9, 0, if ready then 210 else 186),
		ClipsDescendants = true,
		Parent = view.content,
	}, if ready then Kit.colors.gold elseif done then nil else Kit.colors.edge, ready)
	if not done then
		Scene.image("glow", {
			Position = UDim2.new(0.5, 0, 0, 84),
			Size = UDim2.fromOffset(260, 220),
			ImageColor3 = Kit.colors.gold,
			ImageTransparency = if ready then 0.25 else 0.8 - i * 0.05,
			Parent = card,
		})
	end
	ScreenUtil.line({
		Text = if isToday then "Today" else `Day {i}`,
		TextSize = 25,
		TextColor3 = if ready then Kit.colors.white else Kit.colors.muted,
		Position = UDim2.fromOffset(4, 8),
		Size = UDim2.new(1, -8, 0, 32),
		Parent = card,
	})
	-- Later days pay more, and their star shows it.
	Icons.create(if done then "check" else "star", if done then 46 else 50 + i * 3, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 86),
		Parent = card,
	})
	ScreenUtil.line({
		Text = if done then "Claimed" else tostring(Daily.REWARDS[i]),
		TextSize = if done then 23 else 44,
		TextColor3 = if done then Kit.colors.muted else Kit.colors.text,
		Position = UDim2.fromOffset(4, 128),
		Size = UDim2.new(1, -8, 0, 48),
		Parent = card,
	})
end

local function questCard(quest)
	local complete = quest.progress >= quest.goal
	local card = ScreenUtil.card({
		Name = "Quest",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 150),
		Parent = view.content,
	}, Kit.colors.crystal, complete and not quest.claimed)
	ScreenUtil.line({
		Text = quest.text,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(22, 14),
		Size = UDim2.new(1, -460, 0, 46),
		Parent = card,
	})
	Icons.row(
		{ Position = UDim2.new(1, -420, 0, 14), Size = UDim2.fromOffset(130, 46), Parent = card },
		"star",
		40,
		{ Text = `+{quest.stars}`, FontFace = Kit.fontBold, TextSize = 34, TextColor3 = Kit.colors.gold }
	)
	local _, set = Kit.bar(
		{ Position = UDim2.fromOffset(22, 84), Size = UDim2.new(1, -310, 0, 40), Parent = card },
		Kit.colors.blue
	)
	set(quest.progress / math.max(quest.goal, 1), `{math.min(quest.progress, quest.goal)} / {quest.goal}`)
	local button = Kit.button({
		Name = "ClaimQuest",
		Text = "CLAIM",
		Color = Kit.colors.orange,
		TextSize = 32,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -20, 0.5, 0),
		Size = UDim2.fromOffset(240, 100),
		Parent = card,
	}, function()
		claim("claimQuest")
	end)
	if quest.claimed then
		Kit.setButton(button, "Done today", Kit.colors.gray, false)
	elseif not complete then
		Kit.setButton(button, "Quest of the day", Kit.colors.gray, false)
	end
	if not complete or quest.claimed then
		button.TextSize = 24
	end
end

local function render()
	Kit.clear(view.content)
	local profile = Store.get("profile")
	if not profile then
		Kit.label({ Text = "Loading...", Parent = view.content })
		return
	end
	local daily = profile.daily
	for i = 1, #Daily.REWARDS do
		dayCard(i, daily.day, daily.canClaim)
	end
	local button = Kit.button({
		Name = "ClaimDaily",
		Text = "CLAIM TODAY'S STARS",
		Color = Kit.colors.orange,
		TextSize = 36,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 228),
		Size = UDim2.fromOffset(460, 96),
		Parent = view.content,
	}, function()
		claim("claimDaily")
	end)
	if not daily.canClaim then
		button.TextSize = 27
		Kit.setButton(button, "Come back tomorrow for more", Kit.colors.gray, false)
	end
	questCard(profile.quest)
end

function DailyScreen.start()
	view = ScreenUtil.stage("Daily", "Daily Spoils", Kit.colors.gold, true)
	view.start(render)
end

return DailyScreen
