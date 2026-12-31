-- While you are a hero: STRIKE under the right thumb, your special next to it and a small way out.
-- The keys belong to world/Possess, here they are only shown. Bottom left stays free for the thumbstick.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local HeroStats = require(Shared.HeroStats)
local Store = require(script.Parent.Parent.Store)
local Possess = require(script.Parent.Parent.world.Possess)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local HeroIcon = require(script.Parent.HeroIcon)
local Specials = require(script.Parent.Specials)

local BattleButtons = {}

local STRIKE_SIZE = 164
local STEEL = Color3.fromRGB(96, 40, 32)

local ui = {}
local tickSpecial, specialKey, swapKey

local function mine()
	local run, towerId = Store.get("run"), Store.get("possess")
	return run and towerId and run.towers[towerId], run
end

-- The face of the hero you would be next.
local function refreshSwap()
	local tower = Possess.pick()
	ui.swap.Visible = tower ~= nil
	local key = tower and `{tower.heroId}/{tower.level}/{tower.skin}`
	if not tower or key == swapKey then
		return
	end
	swapKey = key
	if ui.face then
		ui.face:Destroy()
	end
	ui.face = HeroIcon.create({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.84, 0.84),
		Parent = ui.swap,
	}, tower.heroId, tower.level, tower.skin)
	ui.face:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
end

local function refresh()
	local tower = mine()
	ui.group.Visible = tower ~= nil
	if not tower then
		return
	end
	refreshSwap()
	local key = `{tower.id}/{tower.level}/{tower.skin}`
	if key ~= specialKey then
		specialKey = key
		if ui.special then
			ui.special:Destroy()
		end
		ui.special, tickSpecial = Specials.button(
			{
				Name = "Special",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -196, 1, -20),
				Size = UDim2.fromOffset(108, 108),
				Parent = ui.group,
			},
			tower.heroId,
			tower.level,
			tower.skin,
			function()
				HudKit.request("special", { towerId = Store.get("possess") })
			end
		)
		HudKit.key(ui.special, "Q", UDim2.fromScale(0.5, 0.02))
	end
end

local function tick()
	local tower, run = mine()
	if not tower or not ui.group.Visible then
		return
	end
	local stunned = HudKit.left(tower.stunnedUntil)
	local wait = Possess.strikeIn()
	ui.setRing(if stunned > 0 then 0 else 1 - wait / Balance.STRIKE_COOLDOWN)
	ui.chains.Visible = stunned > 0
	ui.icon.Visible = stunned <= 0
	ui.strikeLabel.Text = if stunned > 0 then "STUNNED" else "STRIKE"
	ui.strike.BackgroundColor3 = if wait > 0 or stunned > 0 then STEEL else Color3.fromRGB(196, 54, 30)
	tickSpecial(
		math.max(HudKit.left(tower.readyAt), stunned),
		HeroStats.specialCooldown(tower.heroId, tower.trait) / (run.speed or 1)
	)
end

function BattleButtons.start(root: Frame)
	ui.group = Kit.make("Frame", {
		Name = "Battle",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = root,
	})
	ui.strike = HudKit.round({
		Name = "Strike",
		Color = Color3.fromRGB(196, 54, 30),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(STRIKE_SIZE, STRIKE_SIZE),
		Parent = ui.group,
	}, function()
		-- Possess.strike waits for the server; the button has to feel every tap.
		task.spawn(Possess.strike)
	end)
	local _, setRing = HudKit.ring(ui.strike, Kit.colors.gold, 3)
	ui.setRing = setRing
	for name, icon in { icon = "strike", chains = "chains" } do
		ui[name] = Icons.create(icon, 88, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			ZIndex = 2,
			Parent = ui.strike,
		})
	end
	ui.strikeLabel = Kit.title({
		Text = "STRIKE",
		TextSize = 25,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.new(1, 0, 0, 30),
		ZIndex = 4,
		Parent = ui.strike,
	})
	HudKit.key(ui.strike, "SPACE", UDim2.fromScale(0.5, 0.02))

	HudKit.anchors.strike = ui.strike

	ui.swap = HudKit.round({
		Name = "SwapHero",
		Color = Kit.colors.paper,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -166, 1, -126),
		Size = UDim2.fromOffset(HudKit.TOUCH, HudKit.TOUCH),
		Parent = ui.group,
	}, function()
		task.spawn(Possess.fight)
	end)
	local badge = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.86, 0.86),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 5,
		Parent = ui.swap,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Kit.rim(1) })
	Icons.create("swap", 26, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 6,
		Parent = badge,
	})
	HudKit.key(ui.swap, "R", UDim2.fromScale(0.5, 0.02))

	local leave = Kit.button({
		Name = "LeaveHero",
		Text = "",
		Color = Kit.colors.paperDark,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 48),
		Size = UDim2.fromOffset(134, HudKit.TOUCH),
		Parent = ui.group,
	}, Possess.stop)
	Icons.create("leave", 38, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, -1),
		Parent = leave,
	})
	Kit.label({
		Text = "Leave\nhero",
		FontFace = Kit.fontBold,
		TextSize = 23,
		LineHeight = 0.9,
		Position = UDim2.fromOffset(56, 0),
		Size = UDim2.new(1, -62, 1, -2),
		Parent = leave,
	})
	HudKit.key(leave, "X", UDim2.fromScale(0, 0))

	Store.observe("run", refresh)
	Store.observe("possess", refresh)
	task.spawn(function()
		while true do
			task.wait()
			tick()
		end
	end)
end

return BattleButtons
