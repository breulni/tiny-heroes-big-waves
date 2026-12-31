-- FIGHT: from the view over the map to your own hero. Bottom left, where the thumbstick is a moment later.
local Store = require(script.Parent.Parent.Store)
local Fight = require(script.Parent.Parent.world.Fight)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)

local FightButton = {}

local SIZE = 148

local holder

local function refresh()
	local run, selection = Store.get("run"), Store.get("selection")
	-- The panel of a defender covers this corner.
	local panel = selection ~= nil and selection.kind == "tower"
	local over = run == nil or run.phase == "won" or run.phase == "lost"
	local visible = not over and not panel and Store.get("fighting") ~= true
	if visible and not holder.Visible then
		Kit.popIn(holder)
	end
	holder.Visible = visible
end

function FightButton.start(root: Frame)
	holder = Kit.make("Frame", {
		Name = "Fight",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -20),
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
	}, Fight.start)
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
	for _, key in { "run", "fighting", "selection" } do
		Store.observe(key, refresh)
	end
end

return FightButton
