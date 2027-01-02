-- A defender grabbed by roots does nothing until a hero comes to help. While you fight, this says who and points
-- the way: above the spot when it is in view, at the edge of the screen when it is not.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Maps = require(Shared.config.Maps)
local Store = require(script.Parent.Parent.Store)
local HeroView = require(script.Parent.Parent.world.HeroView)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local RootAlert = {}

local SHOWN = 2 -- Nightmare grabs two at once
local WIDTH, HEIGHT = 300, 56
-- The arrow stays inside this frame, clear of the buttons: left, right, top, bottom in design pixels.
local LEFT, RIGHT, TOP, BOTTOM = 110, 240, 170, 230
local GREEN = Color3.fromRGB(190, 236, 130)

local screen: Frame
local alerts = {}

local function build()
	local holder = Kit.make("Frame", {
		Name = "Rooted",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = screen,
	})
	local plate = Kit.plate({
		BackgroundColor3 = Color3.fromRGB(58, 84, 36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		Parent = holder,
	})
	local label = Kit.label({
		Text = "",
		FontFace = Kit.fontBold,
		TextScaled = true,
		TextColor3 = GREEN,
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 1, -12),
		ZIndex = 2,
		Parent = plate,
	})
	Kit.make("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 16, Parent = label })
	local arrow =
		Icons.create("up", 62, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3, Parent = holder }, GREEN)
	return { holder = holder, plate = plate, label = label, arrow = arrow }
end

local function spot(run, tower): Vector3?
	local position = HeroView.position(tower.id)
	if position then
		return position
	end
	local map = Maps.get(run.mapId)
	local slot = map and map.slots[tower.slot]
	return if slot and run.origin then run.origin + Vector3.new(slot[1], 0, slot[2]) else nil
end

-- Returns where the arrow goes (design pixels) and how it is turned.
local function aim(target: Vector3): (Vector2, number)
	local camera = workspace.CurrentCamera
	local scale = (screen:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	local size, corner = screen.AbsoluteSize / scale, screen.AbsolutePosition
	local low = Vector2.new(LEFT, TOP)
	local high = Vector2.new(math.max(size.X - RIGHT, LEFT + 1), math.max(size.Y - BOTTOM, TOP + 1))
	local seen = camera:WorldToScreenPoint(target + Vector3.new(0, 8, 0))
	local at = (Vector2.new(seen.X, seen.Y) - corner) / scale
	if seen.Z > 0 and at.X >= low.X and at.X <= high.X and at.Y >= low.Y and at.Y <= high.Y then
		return at, 180
	end
	local relative = camera.CFrame:PointToObjectSpace(target)
	-- Behind the camera counts as down.
	local way =
		Vector2.new(relative.X, if relative.Z > 0 then math.max(relative.Z, -relative.Y) else -relative.Y)
	if way.Magnitude < 0.01 then
		way = Vector2.new(0, 1)
	end
	local middle, half = (low + high) / 2, (high - low) / 2
	local reach =
		math.min(half.X / math.max(math.abs(way.X), 0.001), half.Y / math.max(math.abs(way.Y), 0.001))
	return middle + way * reach, math.deg(math.atan2(way.X, -way.Y))
end

local function update()
	local run = Store.get("run")
	local count = 0
	if run and Store.get("fighting") == true and (run.phase == "wave" or run.phase == "prep") then
		for _, tower in run.towers do
			if count >= SHOWN then
				break
			end
			local left = HudKit.left(tower.rootedUntil)
			local target = if left > 0 then spot(run, tower) else nil
			local def = Heroes.get(tower.heroId)
			if target and def then
				count += 1
				local alert = alerts[count]
				local at, turn = aim(target)
				local inward = if turn == 180
					then Vector2.new(0, -1)
					else -Vector2.new(math.sin(math.rad(turn)), -math.cos(math.rad(turn)))
				local plate = at + inward * 62
				local width = HudKit.width(screen)
				alert.holder.Visible = true
				alert.arrow.Position = UDim2.fromOffset(at.X, at.Y)
				alert.arrow.Rotation = turn
				alert.plate.Position = UDim2.fromOffset(
					math.clamp(plate.X, WIDTH / 2 + 8, math.max(width - WIDTH / 2 - 8, WIDTH / 2 + 8)),
					plate.Y
				)
				alert.label.Text = `ROOTED! Free {string.match(def.name, "^%S+") or def.name}`
			end
		end
	end
	for index = count + 1, SHOWN do
		alerts[index].holder.Visible = false
	end
end

function RootAlert.start(root: Frame)
	screen = root
	for index = 1, SHOWN do
		alerts[index] = build()
	end
	RunService.PreRender:Connect(update)
end

return RootAlert
