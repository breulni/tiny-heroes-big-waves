-- WAR CRY: the round fire button in the right thumb's corner. The ring fills with every kill, a full one burns,
-- and while the cry lasts it counts down.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Balance)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local Vignette = require(script.Parent.Vignette)

local WarCry = {}

local SIZE = 136
local SMALL = 104 -- while you are a hero, STRIKE has the corner
local GUARD = 0.7 -- START sits in the same spot; a late tap on it must not waste the cry
local COLD = Color3.fromRGB(70, 44, 40)
local HOT = Color3.fromRGB(214, 62, 20)
local EMBER = Color3.fromRGB(255, 132, 44)
-- x, y, size, turn of the flames around the rim
local FLAMES = {
	{ 0.04, 0.42, 0.56, -30 },
	{ 0.22, 0.16, 0.7, -14 },
	{ 0.5, 0.02, 0.86, 3 },
	{ 0.78, 0.15, 0.7, 14 },
	{ 0.96, 0.42, 0.56, 30 },
}

local ui = {}
local state
local visibleSince = 0

local function setState(new)
	if state == new then
		return
	end
	local before = state
	state = new
	ui.fire.Visible = new ~= "charging"
	ui.glow.Visible = new ~= "charging"
	ui.horn.Visible = new ~= "active"
	ui.count.Visible = new == "active"
	ui.button.BackgroundColor3 = if new == "charging" then COLD else HOT
	ui.setColor(if new == "active" then Kit.colors.gold else EMBER)
	if new == "ready" and before then
		Kit.bump(ui.holder, 1.35)
	end
end

local function layout()
	local run = Store.get("run")
	local possessed = Store.get("possess") ~= nil
	local visible = run ~= nil and run.phase == "wave"
	if visible and not ui.holder.Visible then
		visibleSince = os.clock()
		Kit.popIn(ui.holder)
	end
	ui.holder.Visible = visible
	local size = if possessed then SMALL else SIZE
	ui.holder.Size = UDim2.fromOffset(size, size)
	ui.holder.Position = if possessed
		then UDim2.new(1, -38, 1, -204)
		elseif HudKit.walkingOnTouch() then UDim2.new(1, -18, 1, -240)
		else UDim2.new(1, -18, 1, -20)
end

local function tick()
	local run = Store.get("run")
	if not run or not ui.holder.Visible then
		return
	end
	local active = HudKit.left(run.overdriveUntil)
	if active > 0 then
		setState("active")
		ui.setRing(active / (Balance.OVERDRIVE_TIME / (run.speed or 1)))
		ui.count.Text = tostring(math.ceil(active))
	else
		local energy = run.energy or 0
		setState(if energy >= 1 then "ready" else "charging")
		ui.setRing(energy)
	end
end

function WarCry.fire()
	if state == "ready" and ui.holder.Visible and os.clock() - visibleSince > GUARD then
		HudKit.request("overdrive")
	elseif state == "charging" then
		Kit.bump(ui.horn, 1.15)
	end
end

local function buildFire()
	ui.fire = Kit.make("Frame", {
		Name = "Fire",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Visible = false,
		Parent = ui.holder,
	})
	for i, flame in FLAMES do
		local icon = Icons.create("ember", 1, {
			AnchorPoint = Vector2.new(0.5, 0.75),
			Position = UDim2.fromScale(flame[1], flame[2] + 0.1),
			Size = UDim2.fromScale(flame[3], flame[3]),
			Rotation = flame[4],
			Parent = ui.fire,
		})
		if not GuiService.ReducedMotionEnabled then
			local scale = Kit.make("UIScale", { Scale = 0.86, Parent = icon })
			local info =
				TweenInfo.new(0.22 + i * 0.045, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(scale, info, { Scale = 1.16 }):Play()
			TweenService:Create(icon, info, { Rotation = flame[4] + (if i % 2 == 0 then 9 else -9) }):Play()
		end
	end
end

function WarCry.start(root: Frame)
	ui.holder = Kit.make("Frame", {
		Name = "WarCry",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Visible = false,
		Parent = root,
	})
	ui.glow = Kit.glow(ui.holder, Color3.fromRGB(255, 96, 30), UDim2.fromScale(2.3, 2.3), -1)
	Kit.pulse(ui.glow, 1.14)
	buildFire()
	ui.button = HudKit.round({
		Name = "Cry",
		Color = COLD,
		Size = UDim2.fromScale(1, 1),
		Parent = ui.holder,
	}, WarCry.fire)
	local _, setRing, setColor = HudKit.ring(ui.button, EMBER, 3)
	ui.setRing, ui.setColor = setRing, setColor
	ui.horn = Icons.create("horn", 1, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
		Parent = ui.button,
	})
	ui.count = Kit.title({
		Text = "",
		TextSize = 60,
		TextColor3 = Color3.fromRGB(255, 232, 160),
		Position = UDim2.fromScale(0, -0.1),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Visible = false,
		Parent = ui.button,
	})
	Kit.title({
		Text = "WAR CRY",
		TextSize = 25,
		TextWrapped = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.75),
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 4,
		Parent = ui.button,
	})
	HudKit.key(ui.button, "E", UDim2.fromScale(0.5, 0.02))
	HudKit.anchors.warcry = ui.holder
	setState("charging")

	Store.observe("run", function()
		layout()
		tick()
	end)
	Store.observe("possess", layout)
	Store.observe("walking", layout)
	Store.observe("events", function(events)
		local run = Store.get("run")
		for _, event in run and events or {} do
			if event.t == "overdrive" and not Store.get("result") then
				Vignette.burn((event.duration or Balance.OVERDRIVE_TIME) / (run.speed or 1))
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			tick()
		end
	end)
end

return WarCry
