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
local Sound = require(script.Parent.Sound)

local HeroView = {}

local SWING_TIME = 0.32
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

local function buildModel(view, tower)
	local cframe = if view.model then view.cframe else facing(tower.slot)
	if view.model then
		view.model:Destroy()
	end
	local model = HeroModels.build(tower.heroId, tower.level, tower.skin)
	model:ScaleTo(SCALE[tower.level])
	model:PivotTo(cframe)
	model.Parent = folder
	view.model, view.cframe, view.level, view.skin = model, cframe, tower.level, tower.skin
	view.height = (model:GetAttribute("Height") or 5) * SCALE[tower.level]
	view.swing = model:FindFirstChild("Swing")
	view.swingRest = view.swing and cframe:ToObjectSpace(view.swing:GetPivot())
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
			view = { heroId = tower.heroId, slot = tower.slot, swingAt = -1 }
			view.board = billboard("Tower" .. id, slotPosition(tower.slot), UDim2.fromScale(7, 6), function()
				local selection = Store.get("selection")
				local same = selection and selection.kind == "tower" and selection.towerId == id
				Store.set("selection", if same then nil else { kind = "tower", towerId = id })
				Sound.play("click")
			end)
			towers[id] = view
			buildModel(view, tower)
		elseif view.level ~= tower.level or view.skin ~= tower.skin then
			buildModel(view, tower)
		end
	end
	HeroView.refreshSelection()
end

function HeroView.position(id)
	local view = towers[id]
	return view and view.cframe.Position, view
end

-- Turns the hero to its target and starts the swing.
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

function HeroView.step()
	local now = os.clock()
	for _, view in towers do
		local t = (now - view.swingAt) / SWING_TIME
		if t <= 1 then
			view.active = true
			local kick = math.sin(t * math.pi)
			view.model:PivotTo(view.cframe * CFrame.new(0, kick * 0.35, 0))
			if view.swing then
				view.swing:PivotTo(view.model:GetPivot() * view.swingRest * CFrame.Angles(-kick * 1.1, 0, 0))
			end
		elseif view.active then
			view.active = false
			view.model:PivotTo(view.cframe)
			if view.swing then
				view.swing:PivotTo(view.cframe * view.swingRest)
			end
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
