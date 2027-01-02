-- Hits in a row while you attack yourself: a big number that jumps with every blow, the rank you reached and a bar
-- that runs empty when you stop hitting. The server counts, this only shows it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Classes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Classes)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)

local ComboMeter = {}

local SHOW_FROM = 3 -- one or two hits are not a combo
local COLORS = {
	Color3.fromRGB(255, 214, 90),
	Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(255, 60, 50),
}

local ui = {}
local hits, endsAt = 0, 0
local rank

local function hide()
	hits, rank = 0, nil
	ui.holder.Visible = false
end

local function onBlow(event)
	if event.streak < hits then
		rank = nil -- a new row
	end
	local grew = event.streak > hits
	hits = event.streak
	if #event.targets > 0 then
		endsAt = os.clock() + Classes.STREAK_BREAK
	end
	if hits < SHOW_FROM or not grew then
		return
	end
	local reached = Classes.streak(hits)
	ui.holder.Visible = true
	ui.count.Text = tostring(hits)
	local color = if reached then COLORS[table.find(Classes.STREAKS, reached) :: number] else Kit.colors.white
	ui.count.TextColor3, ui.fill.BackgroundColor3 = color, color
	ui.rank.TextColor3 = color
	ui.rank.Text = if reached then `{reached.name}  +{math.floor(reached.bonus * 100 + 0.5)}%` else "COMBO"
	if reached ~= rank then
		rank = reached
		Sound.play("execute")
		Kit.bump(ui.holder, 1.35)
	else
		Kit.bump(ui.count, 1.18)
	end
end

local function tick()
	if not ui.holder.Visible then
		return
	end
	local left = endsAt - os.clock()
	local run = Store.get("run")
	-- between waves the card of the next wave stands here
	local resting = not run or run.phase == "prep"
	if left <= 0 or resting or not Store.get("fighting") or Players.LocalPlayer:GetAttribute("HeroDown") then
		hide()
		return
	end
	ui.fill.Size = UDim2.fromScale(left / Classes.STREAK_BREAK, 1)
end

function ComboMeter.start(root: Frame)
	ui.holder = Kit.make("Frame", {
		Name = "Combo",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 172),
		Size = UDim2.fromOffset(200, 124),
		Visible = false,
		Parent = root,
	})
	ui.count = Kit.title({
		Text = "",
		FontFace = Kit.fontTitle,
		TextSize = 86,
		TextWrapped = false,
		Size = UDim2.new(1, 0, 0, 78),
		Parent = ui.holder,
	})
	ui.rank = Kit.title({
		Text = "",
		TextSize = 24,
		TextWrapped = false,
		Position = UDim2.fromOffset(0, 78),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = ui.holder,
	})
	local bar = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.3,
		Position = UDim2.new(0.5, -80, 0, 110),
		Size = UDim2.fromOffset(160, 9),
		Parent = ui.holder,
	}, { Kit.corner(4) })
	ui.fill = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), Parent = bar }, { Kit.corner(4) })
	local me = Players.LocalPlayer.UserId
	Store.observe("events", function(events)
		for _, event in events or {} do
			if event.t == "blow" and event.user == me and event.streak then
				onBlow(event)
			end
		end
	end)
	RunService.PreRender:Connect(tick)
end

return ComboMeter
