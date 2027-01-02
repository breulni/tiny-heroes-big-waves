-- START in the right thumb's corner while the team prepares, and the speed button at the top. Leader only.
local Players = game:GetService("Players")
local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Balance)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local TopBar = require(script.Parent.TopBar)
local RunInfo = require(script.Parent.RunInfo)

local WaveControls = {}

local GUARD = 0.5 -- the War Cry button was here a moment ago

local localId
local ui = {}
local visibleSince = 0

function WaveControls.startWave()
	if ui.start.Visible and os.clock() - visibleSince > GUARD then
		HudKit.request("startWave")
	end
end

-- Coins for calling the wave now. The server's number shrinks with the time that is left.
local function earlyBonus(run): number
	local left = TopBar.prepLeft()
	if not left or (run.earlyBonus or 0) <= 0 or (run.prepLeft or 0) <= 0 then
		return 0
	end
	return math.floor(run.earlyBonus * math.min(1, left * (run.speed or 1) / run.prepLeft))
end

local function tick()
	local run = Store.get("run")
	if not run or not ui.start.Visible then
		return
	end
	local bonus = earlyBonus(run)
	ui.bonus.Visible = bonus > 0
	ui.bonusText.Text = `+{bonus}`
	ui.startText.Size = UDim2.new(1, if bonus > 0 then -160 else -74, 1, -2)
	local left = TopBar.prepLeft()
	ui.countdown.Text = if left and left > 0 then `Next wave in {math.ceil(left)}` else ""
end

-- While you fight the list of the next wave is gone: one line with its name above the countdown.
local function showWave(run, visible: boolean, lift: number)
	local wave = if visible then RunInfo.wave(run.character, run.preview) else nil
	ui.wave.Visible = wave ~= nil
	ui.wave.Position = UDim2.new(1, -14, 1, -142 - lift)
	local key = if wave then `{wave.name}:{wave.answer}` else nil
	if not wave or key == ui.waveKey then
		return
	end
	ui.waveKey = key
	Kit.clear(ui.wave)
	local icons = RunInfo.icons(wave.answer)
	for index, name in icons do
		Icons.create(name, 32, {
			Position = UDim2.fromOffset(8 + (index - 1) * 32, 6),
			ZIndex = 2,
			Parent = ui.wave,
		})
	end
	local label = Kit.label({
		Text = string.upper(wave.name),
		FontFace = Kit.fontBold,
		TextScaled = true,
		TextColor3 = Kit.colors.gold,
		Position = UDim2.fromOffset(14 + #icons * 32, 4),
		Size = UDim2.new(1, -22 - #icons * 32, 1, -8),
		ZIndex = 2,
		Parent = ui.wave,
	})
	Kit.make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 16, Parent = label })
end

local function refresh()
	local run = Store.get("run")
	if not run then
		return
	end
	local leader = run.leader == localId
	local prep = run.phase == "prep" and not run.relicChoice
	local fighting = Store.get("fighting") == true
	if prep and leader and not ui.start.Visible then
		visibleSince = os.clock()
		ui.start.Visible = true
		Kit.popIn(ui.start)
	end
	ui.start.Visible = prep and leader
	ui.countdown.Visible = prep
	ui.waiting.Visible = prep and not leader and not fighting
	if ui.waiting.Visible then
		local name = "the leader"
		for _, player in run.players do
			if player.userId == run.leader then
				name = player.name
			end
		end
		ui.waiting.Text = `Waiting for {name}`
	end
	local lift = if fighting then 196 else 0
	ui.start.Position = UDim2.new(1, -14, 1, -16 - lift)
	ui.countdown.Position = UDim2.new(1, -14, 1, -110 - lift)
	ui.waiting.Position = UDim2.new(1, -14, 1, -76 - lift)

	showWave(run, prep and fighting, lift)

	ui.speed.Visible = leader and (run.phase == "prep" or run.phase == "wave")
	ui.speedText.Text = `{run.speed or 1}x`
	tick()
end

function WaveControls.start(root: Frame)
	localId = Players.LocalPlayer.UserId
	ui.start = Kit.button({
		Name = "StartWave",
		Text = "",
		Color = Color3.fromRGB(214, 78, 26),
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(262, 90),
		Visible = false,
		Parent = root,
	}, WaveControls.startWave)
	Icons.create("swords", 54, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, -2),
		Parent = ui.start,
	})
	ui.startText = Kit.title({
		Text = "START",
		TextSize = 38,
		TextWrapped = false,
		Position = UDim2.fromOffset(70, 0),
		Size = UDim2.new(1, -74, 1, -2),
		Parent = ui.start,
	})
	ui.bonus, ui.bonusText = Icons.row(
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 0),
			Size = UDim2.new(0, 82, 1, -2),
			Parent = ui.start,
		},
		"coin",
		28,
		{
			Text = "",
			FontFace = Kit.fontBold,
			TextSize = 26,
			TextColor3 = Color3.fromRGB(255, 226, 150),
		}
	)
	HudKit.key(ui.start, "F", UDim2.fromScale(0, 0))
	ui.countdown = Kit.title({
		Text = "",
		TextSize = 29,
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(262, 28),
		Parent = root,
	})
	ui.waiting = Kit.title({
		Text = "",
		TextSize = 25,
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(262, 32),
		Visible = false,
		Parent = root,
	})
	ui.wave = Kit.plate({
		Name = "WaveName",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(262, 44),
		Visible = false,
		Parent = root,
	})
	ui.speed = Kit.button({
		Name = "Speed",
		Text = "",
		Color = Kit.colors.paperDark,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -104, 0, 0),
		Size = UDim2.fromOffset(HudKit.TOUCH, HudKit.TOUCH),
		Parent = TopBar.lifted(root, "Speed", 4, HudKit.TOUCH),
	}, function()
		local run = Store.get("run")
		if run then
			local index = table.find(Balance.SPEEDS, run.speed) or 1
			HudKit.request("setSpeed", { speed = Balance.SPEEDS[index % #Balance.SPEEDS + 1] })
		end
	end)
	Icons.create("speed", 34, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.33),
		Parent = ui.speed,
	})
	ui.speedText = Kit.label({
		Text = "1x",
		FontFace = Kit.fontBold,
		TextSize = 24,
		TextColor3 = Kit.colors.gold,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.74),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = ui.speed,
	})
	HudKit.anchors.start = ui.countdown
	Store.observe("run", refresh)
	Store.observe("fighting", refresh)
	task.spawn(function()
		while true do
			task.wait(0.2)
			tick()
		end
	end)
end

return WaveControls
