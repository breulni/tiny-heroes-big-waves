-- While you fight: ATTACK under the right thumb (hold it), your skill beside it, your health in the middle and BUILD
-- to go back to the map. Bottom left stays free for the thumbstick. The keys belong to world/Fight.
local Players = game:GetService("Players")
local Store = require(script.Parent.Parent.Store)
local Fight = require(script.Parent.Parent.world.Fight)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local Toast = require(script.Parent.Toast)
local BossBar = require(script.Parent.BossBar)

local BattleButtons = {}

local ATTACK_SIZE = 168
local SKILL_SIZE = 112
local STEEL = Color3.fromRGB(70, 44, 40)
local ATTACK_ICONS = { Warrior = "strike", Paladin = "hammer", Mage = "firebolt", Ranger = "bow" }
local SKILL_ICONS = { Earthbreaker = "quake", HolyGround = "sun", Meteor = "meteor", ArrowStorm = "arrows" }
local HEALTHY, WEAK = Color3.fromRGB(110, 210, 90), Color3.fromRGB(226, 60, 44)

local ui = {}
local dressed -- the class these buttons show now

local function dress()
	local classId, def = Fight.classId(), Fight.class()
	if not def or classId == dressed then
		return
	end
	dressed = classId
	for _, name in { "attackIcon", "skillIcon" } do
		if ui[name] then
			ui[name]:Destroy()
		end
	end
	ui.attackIcon = Icons.create(ATTACK_ICONS[classId], 90, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		ZIndex = 2,
		Parent = ui.attack,
	})
	ui.skillIcon = Icons.create(SKILL_ICONS[def.skill.id], 70, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
		Parent = ui.skill,
	})
	ui.name.Text = string.upper(def.name)
	ui.name.TextColor3 = def.color
end

local function refresh()
	ui.group.Visible = Store.get("fighting") == true
	if ui.group.Visible then
		dress()
	else
		Fight.press(false)
	end
end

local function tick()
	local def = Fight.class()
	if not ui.group.Visible or not def then
		return
	end
	local down = Fight.isDown()
	ui.setAttack(if down then 0 else 1 - Fight.attackIn() / def.attack.interval)
	ui.attackGlow.Visible = not down and BossBar.wardUp()
	ui.attack.BackgroundColor3 = if down then STEEL else Color3.fromRGB(196, 54, 30)
	local wait = Fight.skillIn()
	ui.setSkill(if down then 0 else 1 - wait / def.skill.cooldown)
	ui.skill.BackgroundColor3 = if down or wait > 0 then STEEL else def.color:Lerp(Kit.colors.ink, 0.35)
	ui.skillGlow.Visible = not down and wait <= 0
	ui.skillWait.Text = if wait > 0 then tostring(math.ceil(wait)) else ""
	local health = Players.LocalPlayer:GetAttribute("HeroHealth") or 1
	if health ~= ui.shownHealth then
		ui.shownHealth = health
		ui.fill.Size = UDim2.fromScale(health, 1)
		ui.fill.BackgroundColor3 = WEAK:Lerp(HEALTHY, math.clamp(health * 1.6 - 0.4, 0, 1))
	end
end

local function useSkill()
	task.spawn(function()
		local ok, message = Fight.skill()
		if ok == false then
			Toast.show(tostring(message), Kit.colors.red)
		end
	end)
end

local function buildHealth()
	local holder = Kit.make("Frame", {
		Name = "Health",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(320, 58),
		Parent = ui.group,
	})
	ui.name = Kit.title({
		Text = "",
		TextSize = 25,
		TextWrapped = false,
		Size = UDim2.new(1, 0, 0, 28),
		Parent = holder,
	})
	local bar = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.15,
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.new(1, 0, 0, 24),
		Parent = holder,
	}, { Kit.corner(6), Kit.rim(2) })
	local inner = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		Parent = bar,
	})
	ui.fill = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), Parent = inner }, {
		Kit.corner(4),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)),
		}),
	})
end

function BattleButtons.start(root: Frame)
	ui.group = Kit.make("Frame", {
		Name = "Battle",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = root,
	})
	ui.attack = HudKit.round({
		Name = "Attack",
		Color = Color3.fromRGB(196, 54, 30),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(ATTACK_SIZE, ATTACK_SIZE),
		Parent = ui.group,
	}, function() end)
	-- Down and up instead of a click: holding the button keeps attacking.
	local finger: InputObject?
	local function isPress(input: InputObject)
		return input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	ui.attack.InputBegan:Connect(function(input)
		if isPress(input) and not finger then
			finger = input
			Fight.press(true)
			-- also when the finger slides off the button before it lets go
			local connection
			connection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				local state = input.UserInputState
				if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
					connection:Disconnect()
					finger = nil
					Fight.press(false)
				end
			end)
		end
	end)
	-- Burns while a boss hides behind a ward: now the hero has to hit.
	ui.attackGlow = Kit.glow(ui.attack, Color3.fromRGB(190, 130, 255), UDim2.fromScale(2, 2), -1)
	ui.attackGlow.Visible = false
	Kit.pulse(ui.attackGlow, 1.18)
	local _, setAttack = HudKit.ring(ui.attack, Kit.colors.gold, 3)
	ui.setAttack = setAttack
	Kit.title({
		Text = "ATTACK",
		TextSize = 26,
		TextWrapped = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.79),
		Size = UDim2.new(1, 0, 0, 30),
		ZIndex = 4,
		Parent = ui.attack,
	})
	HudKit.key(ui.attack, "SPACE", UDim2.fromScale(0.5, 0.02))
	HudKit.anchors.strike = ui.attack

	ui.skill = HudKit.round({
		Name = "Skill",
		Color = STEEL,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -200, 1, -20),
		Size = UDim2.fromOffset(SKILL_SIZE, SKILL_SIZE),
		Parent = ui.group,
	}, useSkill)
	ui.skillGlow = Kit.glow(ui.skill, Kit.colors.gold, UDim2.fromScale(1.9, 1.9), -1)
	Kit.pulse(ui.skillGlow, 1.12)
	local _, setSkill = HudKit.ring(ui.skill, Kit.colors.gold, 3)
	ui.setSkill = setSkill
	ui.skillWait = Kit.title({
		Text = "",
		TextSize = 44,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
		Parent = ui.skill,
	})
	HudKit.key(ui.skill, "Q", UDim2.fromScale(0.5, 0.02))

	local build = Kit.button({
		Name = "Build",
		Text = "",
		Color = Kit.colors.blue,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 48),
		Size = UDim2.fromOffset(150, HudKit.TOUCH),
		Parent = ui.group,
	}, Fight.stop)
	Icons.create("map", 42, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, -1),
		Parent = build,
	})
	Kit.title({
		Text = "BUILD",
		TextSize = 28,
		TextWrapped = false,
		Position = UDim2.fromOffset(54, 0),
		Size = UDim2.new(1, -60, 1, -2),
		Parent = build,
	})
	HudKit.key(build, "R", UDim2.fromScale(0, 0))
	HudKit.anchors.build = build
	buildHealth()

	Store.observe("run", refresh)
	Store.observe("fighting", refresh)
	Players.LocalPlayer:GetAttributeChangedSignal("Hero"):Connect(dress)
	task.spawn(function()
		while true do
			task.wait()
			tick()
		end
	end)
end

return BattleButtons
