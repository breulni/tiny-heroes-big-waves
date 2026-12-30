-- Pointer hints for the very first run. Only labels: nothing here ever takes input.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local TowerPanel = require(script.Parent.TowerPanel)

local Tutorial = {}

local localId
local gui, holder, label, arrow
local upgraded = false

-- Each spot sits next to what it points at, matching the Hud layout.
local function spot(name)
	local touch = Store.get("walking") and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if name == "bar" then
		return Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -150), false
	elseif name == "map" then
		return Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -112), false
	elseif name == "start" then
		if touch then
			return Vector2.new(1, 1), UDim2.new(1, -12, 1, -262), true
		end
		return Vector2.new(1, 1), UDim2.new(1, -12, 1, -210), false
	end
	return Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 120), false
end

local function show(text, name)
	local anchor, position, pointsUp = spot(name)
	holder.AnchorPoint = anchor
	holder.Position = position
	label.Text = text
	label.Position = UDim2.fromOffset(0, if pointsUp then 36 else 0)
	arrow.Position = UDim2.fromOffset(0, if pointsUp then 0 else 50)
	arrow.Text = if pointsUp then "▲" else "▼"
	arrow.Visible = name ~= "map" and name ~= "upgrade"
	gui.Enabled = true
end

local function update()
	local profile, run, selection = Store.get("profile"), Store.get("run"), Store.get("selection")
	gui.Enabled = false
	if not profile or profile.stats.runs ~= 0 or not run or Store.get("result") then
		return
	end

	local placed, affordable = false, false
	for _, tower in run.towers do
		if tower.owner ~= localId then
			continue
		end
		placed = true
		if tower.level > 1 then
			upgraded = true
		end
		local cost = TowerPanel.upgradeCost(tower.heroId, tower.trait, tower.level)
		if tower.level < 3 and cost and run.coins >= cost then
			affordable = true
		end
	end
	if selection and selection.kind == "tower" then
		return
	end

	if selection and selection.kind == "place" then
		show("2. Tap a glowing spot", "map")
	elseif not placed then
		show("1. Tap a hero", "bar")
	elseif run.phase == "prep" and run.wave <= 1 and run.leader == localId and not upgraded then
		show("3. Press Start wave", "start")
	elseif affordable and not upgraded then
		show("Tap your hero to upgrade", "upgrade")
	end
end

function Tutorial.start()
	localId = Players.LocalPlayer.UserId
	local root
	root, gui = Kit.screen("Tutorial", 3)
	gui.Enabled = false
	holder =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 86), Parent = root })
	local mover =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = holder })
	label = Kit.label({
		Text = "",
		FontFace = Kit.fontBold,
		TextSize = 24,
		BackgroundTransparency = 0,
		BackgroundColor3 = Kit.colors.gold,
		Size = UDim2.fromOffset(300, 48),
		Parent = mover,
	})
	Kit.corner(14).Parent = label
	Kit.make("UIStroke", {
		Color = Kit.colors.ink,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = label,
	})
	arrow = Kit.title({
		Text = "▼",
		TextColor3 = Kit.colors.gold,
		TextSize = 34,
		Size = UDim2.fromOffset(300, 34),
		Parent = mover,
	})
	if not GuiService.ReducedMotionEnabled then
		TweenService:Create(
			mover,
			TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromOffset(0, -8) }
		):Play()
	end

	for _, key in { "profile", "run", "selection", "result", "walking" } do
		Store.observe(key, update)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
end

return Tutorial
