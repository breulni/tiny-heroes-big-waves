-- FIGHT: one tap and you are your hero. Bottom left, where the thumbstick is a moment later.
local Store = require(script.Parent.Parent.Store)
local Possess = require(script.Parent.Parent.world.Possess)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local Toast = require(script.Parent.Toast)

local FightButton = {}

local SIZE = 148

local holder
local busy = false

function FightButton.press()
	if busy or not holder.Visible then
		return
	end
	busy = true
	local ok, message = Possess.fight()
	busy = false
	if not ok then
		Toast.show(tostring(message), Kit.colors.red)
	end
end

local function refresh()
	local selection = Store.get("selection")
	-- The hero panel covers this corner and has a FIGHT button of its own.
	local panel = selection ~= nil and selection.kind == "tower"
	local visible = Store.get("possess") == nil and not panel and Possess.pick() ~= nil
	if visible and not holder.Visible then
		Kit.popIn(holder)
	end
	holder.Visible = visible
	holder.Position = UDim2.new(0, 18, 1, if HudKit.walkingOnTouch() then -240 else -20)
end

function FightButton.start(root: Frame)
	holder = Kit.make("Frame", {
		Name = "Fight",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(SIZE, SIZE),
		Visible = false,
		Parent = root,
	})
	local glow = Kit.glow(holder, Kit.colors.gold, UDim2.fromScale(1.9, 1.9), -1)
	Kit.pulse(glow, 1.1)
	local button = HudKit.round({
		Name = "Button",
		Color = Color3.fromRGB(214, 142, 40),
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	}, FightButton.press)
	Icons.create("become", 84, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		ZIndex = 2,
		Parent = button,
	}, Color3.fromRGB(255, 226, 150))
	Kit.title({
		Text = "FIGHT",
		TextSize = 32,
		TextWrapped = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.new(1, 0, 0, 34),
		ZIndex = 4,
		Parent = button,
	})
	HudKit.key(button, "R", UDim2.fromScale(0.5, 0.02))
	HudKit.anchors.fight = holder
	for _, key in { "run", "possess", "selection", "walking" } do
		Store.observe(key, refresh)
	end
end

return FightButton
