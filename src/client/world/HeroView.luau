-- Draws placed heroes, their attack swing, the glowing spots while placing, and the range ring.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.config.Maps)
local HeroStats = require(Shared.HeroStats)
local HeroModels = require(Shared.models.HeroModels)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Kit = require(script.Parent.Parent.ui.Kit)
local Toast = require(script.Parent.Parent.ui.Toast)
local Effects = require(script.Parent.Effects)
local HeroMotion = require(script.Parent.HeroMotion)
local Squash = require(script.Parent.Squash)
local Sound = require(script.Parent.Sound)

local HeroView = {}

local REST_AFTER = 5 -- seconds without attacking before a hero turns back to the camera
local POPS = { place = 0.55, upgrade = 0.55, evolve = 1.5 }
-- Models are drawn larger than built, so they read well on a phone.
local SCALE = { 1.6, 1.5, 1.4, 1.2 }
local folder: Folder
local gui: Instance -- billboards only render when they sit directly in PlayerGui
local origin = Vector3.zero
local slots = {}
local towers = {} -- [towerId] = view
local slotButtons = {}
local ring: Part
local placing = false
local synced = false -- heroes that already stand when you join a run don't pop
local lastStep = 0
local frame = 0

local function slotPosition(index)
	return origin + Vector3.new(slots[index][1], 0.3, slots[index][2])
end

local function showRing(position: Vector3?, radius: number?)
	if not position or not radius then
		ring.Parent = nil
		return
	end
	ring.Size = Vector3.new(0.15, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = folder
end

local function billboard(
	name: string,
	position: Vector3,
	size: UDim2,
	onClick: () -> ()
): (BillboardGui, TextButton)
	local anchor = Instance.new("Attachment")
	anchor.Name = name
	anchor.WorldPosition = position
	anchor.Parent = workspace.Terrain
	local board = Kit.make("BillboardGui", {
		Name = name,
		Adornee = anchor,
		Size = size,
		AlwaysOnTop = true,
		Active = true,
		ResetOnSpawn = false,
		Parent = gui,
	})
	board.Destroying:Connect(function()
		anchor:Destroy()
	end)
	local button = Kit.make("TextButton", {
		Name = "Button",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AutoButtonColor = false,
		Parent = board,
	})
	button.Activated:Connect(onClick)
	return board, button
end

local sending = false
local function place(index)
	local selection = Store.get("selection")
	if sending or not selection or selection.kind ~= "place" then
		return
	end
	sending = true
	local ok, result = Api.request("place", { heroId = selection.heroId, slot = index })
	sending = false
	if ok then
		if Store.get("selection") == selection then
			Store.set("selection", nil)
		end
	else
		Toast.show(tostring(result), Kit.colors.red)
		Sound.play("error")
	end
end

local function placingRange()
	local selection = Store.get("selection")
	if not selection or selection.kind ~= "place" then
		return nil
	end
	local profile = Store.get("profile")
	local owned = profile and profile.heroes[selection.heroId]
	return HeroStats.form(selection.heroId, 1, owned and owned.trait).range
end

function HeroView.start()
	folder = Instance.new("Folder")
	folder.Name = "Heroes"
	folder.Parent = workspace
	gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	ring = Kit.make("Part", {
		Name = "RangeRing",
		Shape = Enum.PartType.Cylinder,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(120, 200, 255),
		Transparency = 0.8,
	})
	Store.observe("selection", function()
		showRing(nil)
		HeroView.refreshSelection()
	end)
end

function HeroView.reset(mapId: string?, arenaOrigin: Vector3?)
	for id in towers do
		HeroView._remove(id)
	end
	for _, board in slotButtons do
		board:Destroy()
	end
	slotButtons = {}
	showRing(nil)
	synced = false
	if not mapId then
		return
	end
	origin, slots = arenaOrigin :: Vector3, Maps.defs[mapId].slots
	for index in slots do
		local position = slotPosition(index)
		local board, button = billboard(
			"Slot" .. index,
			position + Vector3.new(0, 1, 0),
			UDim2.fromScale(8, 8),
			function()
				place(index)
			end
		)
		local dot = Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.72, 0.72),
			BackgroundColor3 = Kit.colors.gold,
			BackgroundTransparency = 0.15,
			Parent = button,
		}, { Kit.corner(100), Kit.stroke(Kit.colors.white, 2) })
		Kit.label({
			Text = "+",
			TextScaled = true,
			FontFace = Kit.fontBold,
			TextColor3 = Kit.colors.white,
			Size = UDim2.fromScale(1, 1),
			Parent = dot,
		})
		button.MouseEnter:Connect(function()
			local range = placingRange()
			if range then
				showRing(position, range)
			end
		end)
		board.Enabled = false
		slotButtons[index] = board
	end
end

function HeroView.refreshSelection()
	local run, selection = Store.get("run"), Store.get("selection")
	placing = run ~= nil and selection ~= nil and selection.kind == "place"
	local taken = {}
	for _, tower in run and run.towers or {} do
		taken[tower.slot] = true
	end
	for index, board in slotButtons do
		board.Enabled = placing and not taken[index]
	end
	for _, view in towers do
		view.board.Enabled = not placing
	end
	local tower = run and selection and selection.kind == "tower" and run.towers[selection.towerId]
	if tower then
		showRing(slotPosition(tower.slot), HeroStats.form(tower.heroId, tower.level, tower.trait).range)
	elseif not placing then
		showRing(nil)
	end
end

function HeroView._remove(id)
	local view = towers[id]
	towers[id] = nil
	view.model:Destroy()
	view.board:Destroy()
end

local function facing(slot)
	-- Face the camera at rest, so the charming side is visible.
	return CFrame.new(slotPosition(slot)) * CFrame.Angles(0, math.pi, 0)
end

local function buildModel(view, tower, pop: string?)
	local cframe = if view.model then view.cframe else facing(tower.slot)
	if view.model then
		view.model:Destroy()
	end
	local model = HeroModels.build(tower.heroId, tower.level, tower.skin)
	model:ScaleTo(SCALE[tower.level])
	model:PivotTo(cframe)
	model.Parent = folder
	view.model, view.cframe, view.level, view.skin = model, cframe, tower.level, tower.skin
	view.shown = cframe
	view.height = (model:GetAttribute("Height") or 5) * SCALE[tower.level]
	view.swing = model:FindFirstChild("Swing")
	view.swingRest = view.swing and cframe:ToObjectSpace(view.swing:GetPivot())
	view.orbit = model:FindFirstChild("Orbit")
	view.orbitRest = view.orbit and cframe:ToObjectSpace(view.orbit:GetPivot())
	view.pop = pop
	view.popAt = os.clock()
	view.squash = if pop then Squash.capture(model) else nil
	view.board.Size = UDim2.fromScale(7.5, view.height + 1.5)
	view.board.StudsOffsetWorldSpace = Vector3.new(0, view.height / 2, 0)
end

-- Makes the scene match the server's list of towers.
function HeroView.sync(run)
	for id in towers do
		if not run.towers[id] then
			HeroView._remove(id)
		end
	end
	for id, tower in run.towers do
		local view = towers[id]
		if not view then
			view = { heroId = tower.heroId, slot = tower.slot, swingAt = -100, phase = tower.slot * 1.7 }
			view.board = billboard("Tower" .. id, slotPosition(tower.slot), UDim2.fromScale(7, 6), function()
				local selection = Store.get("selection")
				local same = selection and selection.kind == "tower" and selection.towerId == id
				Store.set("selection", if same then nil else { kind = "tower", towerId = id })
				Sound.play("click")
			end)
			towers[id] = view
			buildModel(view, tower, if synced then "place" else nil)
		elseif view.level ~= tower.level or view.skin ~= tower.skin then
			local pop = if view.level == tower.level
				then nil
				elseif tower.level == 4 then "evolve"
				else "upgrade"
			buildModel(view, tower, pop)
		end
	end
	synced = true
	HeroView.refreshSelection()
end

function HeroView.position(id)
	local view = towers[id]
	return view and view.cframe.Position, view
end

-- Turns the hero to its target and starts the attack move.
function HeroView.attack(id, target: Vector3?)
	local view = towers[id]
	if not view then
		return
	end
	view.swingAt = os.clock()
	if target then
		local from = view.cframe.Position
		local flat = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		if flat.Magnitude > 0.5 then
			view.cframe = CFrame.lookAlong(from, flat)
		end
	end
end

local function backOut(a)
	local b = a - 1
	return 1 + b * b * (2.7 * b + 1.7)
end

-- returns width, height, lift and spin of a pop at progress a
local function popShape(kind, a)
	if kind == "evolve" then
		if a < 0.55 then
			local rise = a / 0.55
			local size = 0.55 + 0.7 * backOut(rise)
			return size * 0.92, size * 1.1, math.sin(rise * math.pi / 2) * 6, rise * rise * math.pi * 4
		elseif a < 0.68 then
			local fall = (a - 0.55) / 0.13
			return 1.05, 1.35, 6 * (1 - fall * fall), 0
		end
		local land = (a - 0.68) / 0.32
		local wobble = math.cos(land * math.pi * 3) * (1 - land) ^ 2
		return 1 + 0.4 * wobble, 1 - 0.35 * wobble, 0, 0
	end
	if a < 0.3 then
		local fall = a / 0.3
		local height = if kind == "place" then 7 * (1 - fall * fall) else 2.5 * math.sin(fall * math.pi)
		return 0.8, 1.3, height, 0
	end
	local land = (a - 0.3) / 0.7
	local wobble = math.cos(land * math.pi * 3) * (1 - land) ^ 2
	return 1 + 0.35 * wobble, 1 - 0.35 * wobble, 0, 0
end

local function pose(view, now, dt)
	view.shown = view.shown:Lerp(view.cframe, math.min(1, dt * 16))
	local idle = now * 2.4 + view.phase
	local breathe = math.sin(idle)
	local move = HeroMotion.get(view.heroId)
	local t = (now - view.swingAt) / move.time
	local body, arm = CFrame.identity, CFrame.identity
	if t <= 1 then
		body, arm = move.pose(t)
	elseif now - view.swingAt > REST_AFTER then
		view.cframe = facing(view.slot)
	end
	local root = view.shown
		* CFrame.new(0, 0.15 + 0.15 * breathe, 0)
		* CFrame.Angles(0, 0, math.sin(idle * 0.5) * 0.05)
		* body
	view.model:PivotTo(root)
	if view.swing then
		view.swing:PivotTo(root * view.swingRest * CFrame.Angles(math.sin(idle - 1) * 0.07, 0, 0) * arm)
	end
	if view.orbit then
		view.orbit:PivotTo(root * view.orbitRest * CFrame.Angles(0, now * 1.8, 0))
	end
end

-- after a pop wrote the parts one by one, the sub models' pivots need putting back
local function settle(view)
	Squash.restore(view.squash, view.cframe)
	view.squash, view.shown = nil, view.cframe
	view.model.WorldPivot = view.cframe
	if view.swing then
		view.swing.WorldPivot = view.cframe * view.swingRest
	end
	if view.orbit then
		view.orbit.WorldPivot = view.cframe * view.orbitRest
	end
end

function HeroView.step()
	local now = os.clock()
	local dt = math.min(now - lastStep, 0.1)
	lastStep = now
	frame += 1
	Effects.frame(dt)
	local slow = Effects.isSlow()
	for id, view in towers do
		if view.squash then
			local a = (now - view.popAt) / POPS[view.pop]
			if a < 1 then
				local wide, tall, lift, spin = popShape(view.pop, a)
				local root = view.cframe * CFrame.new(0, lift, 0) * CFrame.Angles(0, spin, 0)
				Squash.apply(view.squash, root, wide, tall)
				continue
			end
			settle(view)
		end
		-- on a slow phone, resting heroes are animated every other frame
		if not slow or now - view.swingAt < 1 or (frame + id) % 2 == 0 then
			pose(view, now, if slow then dt * 2 else dt)
		end
	end
end

function HeroView.celebrate(id, level)
	local position, view = HeroView.position(id)
	if not position then
		return
	end
	if level == 4 then
		Effects.evolve(position, view.height)
	else
		Effects.levelUp(position)
	end
end

return HeroView
