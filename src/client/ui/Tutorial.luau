-- Teaches by pointing at the next useful thing during the first runs. Only labels: nothing here takes input, and
-- a hint disappears the moment the player does it.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HeroStats = require(Shared.HeroStats)
local Store = require(script.Parent.Parent.Store)
local HeroView = require(script.Parent.Parent.world.HeroView)
local Banner = require(script.Parent.Banner)
local CornerMenu = require(script.Parent.CornerMenu)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)

local Tutorial = {}

local LATER_RUNS = 3 -- War Cry is explained in one of the first runs
local ONCE_TIME = 7 -- seconds a hint about something optional stays
local FIGHT_TIME = 14 -- fighting yourself is what this game is about, so that one stays longer
local STRIKE_TIME = 18 -- running to the first monsters takes a few seconds
local OPTIONAL = { warcry = ONCE_TIME, fight = FIGHT_TIME, strike = STRIKE_TIME }
local WIDTH, HEIGHT = 360, 56
local BESIDE = 220 -- narrower next to the hero panel, the special buttons are close
local SLIM = 300 -- next to the fight buttons, so the battle stays in sight

local localId
local root, gui, holder, label, arrow
local done = {} -- [hint] = true once the player did it, or saw it long enough
local shown, shownAt
local blows = 0

local function finish(name)
	done[name] = true
end

local function ownTowers(run)
	local list = {}
	for _, tower in run.towers do
		if tower.owner == localId then
			table.insert(list, tower)
		end
	end
	return list
end

-- What to say now: hint, text, and what to point at (a button, a 3D position or nothing).
local function nextHint(profile, run): (string?, string?, any)
	local runs, fights = profile.stats.runs, profile.stats.fights or 0
	if run.phase == "won" or run.phase == "lost" then
		return nil
	end
	local selection = Store.get("selection")
	local fighting = Store.get("fighting") == true
	if run.relicChoice then
		return nil -- the cards explain themselves
	end
	local towers = ownTowers(run)
	if runs == 0 then
		if #towers == 0 then
			if fighting then
				-- First feel what this game is about, then build.
				if run.wave <= 1 and not done.strike then
					if run.phase == "wave" then
						return "strike", "Run at them and hold ATTACK", HudKit.anchors.strike
					end
					return nil
				end
				return "place", "Too many? Build a defender!", HudKit.anchors.build
			end
			if selection and selection.kind == "place" then
				return "place", "Pick a spot. Blue: +25% range", nil
			end
			return "place", "Choose a defender", HudKit.anchors.bar
		end
		if run.phase == "prep" and run.wave <= 1 and run.leader == localId then
			return "start", "Start the wave", HudKit.anchors.start
		end
	end
	-- However many runs somebody played: whoever never fought along gets told.
	if run.phase == "wave" and fights <= 1 then
		if fighting and not done.strike then
			return "strike", "Hold ATTACK: double damage", HudKit.anchors.strike
		elseif not fighting and fights == 0 and not done.fight and not selection then
			return "fight", "Go and FIGHT yourself", HudKit.anchors.fight
		end
	end
	if runs >= LATER_RUNS then
		return nil
	end
	if not done.warcry and (run.energy or 0) >= 1 and run.phase == "wave" then
		return "warcry", "Unleash your War Cry", HudKit.anchors.warcry
	end
	if fighting then
		return nil
	end
	if runs == 0 and not done.special and run.phase == "wave" and not selection then
		for _, tower in towers do
			if HudKit.left(tower.readyAt) <= 0 and HudKit.anchors.special then
				return "special", "Use a special attack", HudKit.anchors.special
			end
		end
	end
	local open = selection and selection.kind == "tower" and selection.towerId
	if runs == 0 and not done.upgrade then
		for _, tower in towers do
			if open and tower.id ~= open then
				continue -- the open panel is about another hero
			end
			local cost = HeroStats.upgradeCost(tower.heroId, tower.trait, tower.level + 1)
			if tower.level < 3 and cost and run.coins >= cost then
				if open then
					return "upgrade", "Upgrade", HudKit.anchors.upgrade
				end
				return "upgrade", "Select a defender to upgrade", HeroView.position(tower.id)
			end
		end
	end
	return nil
end

-- Puts the hint next to its target, on the side where there is room, with the arrow towards it.
local function point(target)
	local scale = (root:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	local size, corner = root.AbsoluteSize / scale, root.AbsolutePosition
	local x, top, bottom
	if typeof(target) == "Instance" and target:IsA("GuiObject") then
		local at = (target.AbsolutePosition - corner) / scale
		local box = target.AbsoluteSize / scale
		x, top, bottom = at.X + box.X / 2, at.Y, at.Y + box.Y
	elseif typeof(target) == "Vector3" then
		local seen, onScreen = workspace.CurrentCamera:WorldToScreenPoint(target + Vector3.new(0, 8, 0))
		if onScreen then
			x, top, bottom = (seen.X - corner.X) / scale, (seen.Y - corner.Y) / scale, seen.Y / scale + 60
		end
	end
	arrow.Visible = x ~= nil
	if not x then
		holder.Size = UDim2.fromOffset(WIDTH, HEIGHT)
		holder.Position = UDim2.new(0.5, 0, 1, -258)
		return
	end
	if typeof(target) == "Instance" and target:IsDescendantOf(HudKit.anchors.panel) then
		-- Next to the hero panel, so it does not cover the other buttons in there.
		local right = (target.AbsolutePosition.X + target.AbsoluteSize.X - corner.X) / scale
		holder.Position = UDim2.fromOffset(right + 50 + BESIDE / 2, top)
		holder.Size = UDim2.fromOffset(BESIDE, HEIGHT)
		arrow.Position = UDim2.new(0, -14, 0.5, 0)
		arrow.Rotation = -90
		return
	end
	if target == HudKit.anchors.strike or target == HudKit.anchors.warcry then
		-- The fight buttons stand close together in the corner: the hint goes to the left of the upper one.
		local upper = HudKit.anchors.warcry or target
		local edge = (upper.AbsolutePosition.X - corner.X) / scale
		local slant = target ~= upper -- the lower button: from above, between its two neighbours
		local middle = (
			upper.AbsolutePosition.Y
			- corner.Y
			+ upper.AbsoluteSize.Y * (if slant then 0.86 else 0.5)
		) / scale
		holder.Size = UDim2.fromOffset(SLIM, HEIGHT)
		holder.Position = UDim2.fromOffset(edge - 44 - SLIM / 2, middle - HEIGHT / 2)
		arrow.Position = UDim2.new(1, 14, if slant then 1 else 0.5, if slant then 2 else 0)
		arrow.Rotation = if slant then 135 else 90
		return
	end
	if target == HudKit.anchors.build then
		-- To the left: the combo counter is right below this button.
		local edge = (target.AbsolutePosition.X - corner.X) / scale
		holder.Size = UDim2.fromOffset(SLIM, HEIGHT)
		holder.Position = UDim2.fromOffset(edge - 44 - SLIM / 2, (top + bottom - HEIGHT) / 2)
		arrow.Position = UDim2.new(1, 14, 0.5, 0)
		arrow.Rotation = 90
		return
	end
	holder.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	local above = top > HEIGHT + 110
	local left = math.clamp(x, WIDTH / 2 + 10, size.X - WIDTH / 2 - 10)
	holder.Position = UDim2.fromOffset(left, if above then top - HEIGHT - 44 else bottom + 44)
	arrow.Position = UDim2.new(
		0.5,
		math.clamp(x - left, -WIDTH / 2 + 30, WIDTH / 2 - 30),
		if above then 1 else 0,
		if above then 14 else -14
	)
	arrow.Rotation = if above then 180 else 0
end

local function update()
	local profile, run = Store.get("profile"), Store.get("run")
	local name, text, target
	if profile and run and not Store.get("result") and not Banner.showing() and not CornerMenu.isOpen() then
		name, text, target = nextHint(profile, run)
	end
	gui.Enabled = name ~= nil
	if not name then
		shown = nil
		return
	end
	if name ~= shown then
		shown, shownAt = name, os.clock()
		Kit.popIn(holder)
	elseif OPTIONAL[name] and os.clock() - shownAt > OPTIONAL[name] then
		finish(name)
	end
	label.Text = text
	point(target)
end

local function onEvents(events)
	local run = Store.get("run")
	for _, event in run and events or {} do
		local tower = event.tower and run.towers[event.tower]
		local mine = tower and tower.owner == localId
		if event.t == "overdrive" then
			finish("warcry")
		elseif mine and (event.t == "special" and not event.auto or event.t == "upgrade") then
			finish(event.t)
		elseif event.t == "blow" and event.user == localId and not event.auto then
			finish("fight")
			blows += 1
			if blows >= 6 then
				finish("strike")
			end
		end
	end
end

function Tutorial.start()
	localId = Players.LocalPlayer.UserId
	root, gui = Kit.screen("Tutorial", 5)
	gui.Enabled = false
	holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		Parent = root,
	})
	local mover = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	local plate = Kit.plate({
		BackgroundColor3 = Color3.fromRGB(92, 62, 24),
		Size = UDim2.fromScale(1, 1),
		Parent = mover,
	})
	label = Kit.label({
		Text = "",
		FontFace = Kit.fontBold,
		TextSize = 28,
		TextColor3 = Color3.fromRGB(255, 232, 170),
		Size = UDim2.new(1, 0, 1, -2),
		ZIndex = 2,
		Parent = plate,
	})
	arrow = Icons.create("up", 40, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 3,
		Parent = mover,
	})
	if not GuiService.ReducedMotionEnabled then
		TweenService:Create(
			mover,
			TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromOffset(0, -8) }
		):Play()
	end
	Store.observe("events", onEvents)
	for _, key in { "profile", "run", "selection", "result", "fighting" } do
		Store.observe(key, update)
	end
	-- The target may move: heroes under the camera, panels that open.
	task.spawn(function()
		while true do
			task.wait(0.15)
			if gui.Enabled or Store.get("run") then
				update()
			end
		end
	end)
end

return Tutorial
