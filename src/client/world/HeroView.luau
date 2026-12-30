-- Draws the heroes of a run: building, pops, attack moves, and the ones that players walk around as.
local Shared = game:GetService("ReplicatedStorage").Shared
local HeroStats = require(Shared.HeroStats)
local HeroModels = require(Shared.models.HeroModels)
local Store = require(script.Parent.Parent.Store)
local Boards = require(script.Parent.Boards)
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local GroundRing = require(script.Parent.GroundRing)
local HeroMoments = require(script.Parent.HeroMoments)
local HeroMotion = require(script.Parent.HeroMotion)
local Possess = require(script.Parent.Possess)
local SlotView = require(script.Parent.SlotView)
local Sound = require(script.Parent.Sound)
local Squash = require(script.Parent.Squash)

local HeroView = {}

local REST_AFTER = 4 -- seconds without attacking before a hero turns back to the camera
local POPS = { place = 0.55, upgrade = 0.55, evolve = 1.5, possess = 0.45 }
local LANDS = { place = 0.165, evolve = 1.02 } -- seconds into the pop at which it touches the ground
-- Models are drawn larger than built, so they read well on a phone.
local SCALE = { 1.84, 1.72, 1.6, 1.38 }
local DRIVEN_SCALE = 1.14
local SHORTEST_MOVE = 0.16
local STRIDE = 0.42 -- radians of run cycle per stud
local CRYSTAL = Color3.fromRGB(80, 200, 255)

local folder: Folder
local towers = {} -- [towerId] = view
local placing = false
local synced = false -- heroes that already stand when you join a run don't pop
local burningUntil = 0 -- overdrive, on os.clock
local lastTowers = nil -- a full state brings a new list; the small updates in between repeat the old one
local lastStep = 0
local frame = 0

function HeroView.start()
	folder = Instance.new("Folder")
	folder.Name = "Heroes"
	folder.Parent = workspace
	Store.observe("selection", function()
		SlotView.ring(nil)
		HeroView.refreshSelection()
	end)
	Store.observe("possess", function()
		HeroView.refreshSelection()
	end)
end

function HeroView._remove(id)
	local view = towers[id]
	towers[id] = nil
	view.model:Destroy()
	view.board:Destroy()
	if view.halo then
		view.halo:Destroy()
	end
end

function HeroView.reset(mapId: string?, arenaOrigin: Vector3?)
	for id in towers do
		HeroView._remove(id)
	end
	synced, burningUntil, lastTowers = false, 0, nil
	SlotView.reset(mapId, arenaOrigin)
end

function HeroView.refreshSelection()
	local run, selection = Store.get("run"), Store.get("selection")
	-- While you are a hero, a tap means STRIKE and must not land on somebody's board.
	local driving = Store.get("possess") ~= nil
	placing = run ~= nil and selection ~= nil and selection.kind == "place" and not driving
	local taken = {}
	for _, tower in run and run.towers or {} do
		taken[tower.slot] = true
	end
	SlotView.show(placing, taken)
	for _, view in towers do
		view.board.Enabled = not placing and not driving
	end
	local tower = run and selection and selection.kind == "tower" and run.towers[selection.towerId]
	if tower and not driving then
		local range = HeroStats.form(tower.heroId, tower.level, tower.trait).range
		SlotView.ring(SlotView.position(tower.slot), range)
	elseif not placing then
		SlotView.ring(nil)
	end
end

local function facing(slot)
	-- Face the camera at rest, so the front is visible.
	return CFrame.new(SlotView.position(slot)) * CFrame.Angles(0, math.pi, 0)
end

-- The shards around a champion become small sparks that draw a ribbon of light.
local function ribbons(orbit)
	for _, shard in orbit:GetChildren() do
		if shard:IsA("BasePart") then
			shard.Size = Vector3.new(0.2, 0.55, 0.2)
			local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
			top.Position, bottom.Position = Vector3.new(0, 0.3, 0), Vector3.new(0, -0.3, 0)
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = top, bottom
			trail.Color = ColorSequence.new(shard.Color)
			trail.Transparency = NumberSequence.new(0.35, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Lifetime = 0.9
			trail.LightEmission, trail.LightInfluence, trail.FaceCamera = 1, 0, true
			top.Parent, bottom.Parent, trail.Parent = shard, shard, shard
		end
	end
end

local JOINTS = { "ArmR", "WingL", "WingR", "Orbit" }

local function buildModel(view, tower, pop: string?)
	local cframe = if view.model then view.cframe else facing(tower.slot)
	if view.model then
		view.model:Destroy()
	end
	local model = HeroModels.build(tower.heroId, tower.level, tower.skin)
	local scale = SCALE[tower.level] * (if tower.driver then DRIVEN_SCALE else 1)
	model:ScaleTo(model:GetScale() * scale)
	model:PivotTo(cframe)
	model.Parent = folder
	view.model, view.cframe, view.shown = model, cframe, cframe
	view.level, view.skin, view.driver = tower.level, tower.skin, tower.driver
	view.height = (model:GetAttribute("Height") or 5) * scale
	view.joints = {}
	for _, name in JOINTS do
		local joint = model:FindFirstChild(name)
		if joint then
			if name == "ArmR" then
				joint.WorldPivot = cframe * HeroMotion.grip(joint, cframe, view.height)
			end
			view.joints[name] = { model = joint, rest = cframe:ToObjectSpace(joint:GetPivot()) }
		end
	end
	-- the rings of the form stay flat on the ground while the body leans; a walking hero has its own ring of light
	view.rings = {}
	for _, item in model:GetChildren() do
		if item:IsA("Part") and item.Shape == Enum.PartType.Cylinder then
			item.Transparency = if tower.driver then 1 else item.Transparency
			table.insert(view.rings, { part = item, rest = cframe:ToObjectSpace(item.CFrame) })
			-- a champion stands on dark stone with a ring of light, not on a glowing plate
			if item.Material == Enum.Material.Neon then
				local light = GroundRing.create("Light", item.Color, 1.6)
				GroundRing.place(light, item.Position + Vector3.new(0, 0.16, 0), item.Size.Y * 0.5)
				light.Parent = if tower.driver then nil else model
				table.insert(view.rings, { part = light, rest = cframe:ToObjectSpace(light.CFrame) })
				item.Material, item.Color = Enum.Material.Slate, Color3.fromRGB(26, 22, 28)
			end
		end
	end
	local orbit = view.joints.Orbit
	if orbit and not Effects.isSlow() then
		ribbons(orbit.model)
	end
	local arm = view.joints.ArmR
	view.hanging = arm ~= nil and HeroMotion.hangs(arm.model, cframe, view.height)
	local muzzle = model.PrimaryPart and model.PrimaryPart:FindFirstChild("Muzzle")
	view.muzzle = if muzzle then CFrame.new(muzzle.Position) else CFrame.new(0, view.height * 0.6, -2)
	view.flames, view.burning = nil, nil
	view.pop, view.popAt = pop, os.clock()
	view.squash = if pop then Squash.capture(model) else nil
	view.board.Size = UDim2.fromScale(7.5, view.height + 1.5)
	view.board.StudsOffsetWorldSpace = Vector3.new(0, view.height / 2, 0)
end

-- Crystal light under the feet, so the whole team sees which hero is alive.
local function setHalo(view, on: boolean)
	if on and not view.halo then
		local halo = GroundRing.create("Halo", CRYSTAL, 2.2, true)
		halo.Parent = folder
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = CRYSTAL, 14, 1.6, false
		light.Parent = halo
		Bursts.loop("glow", halo, CRYSTAL, 2.2, 1.6)
		view.halo = halo
	elseif not on and view.halo then
		view.halo:Destroy()
		view.halo = nil
	end
end

local function toggleSelection(id)
	local selection = Store.get("selection")
	local same = selection and selection.kind == "tower" and selection.towerId == id
	Store.set("selection", if same then nil else { kind = "tower", towerId = id })
	Sound.play("click")
end

local function popFor(view, tower)
	if view.driver ~= tower.driver then
		return "possess"
	elseif view.level == tower.level then
		return nil
	end
	return if tower.level == 4 then "evolve" else "upgrade"
end

-- Makes the scene match the server's list of towers.
function HeroView.sync(run)
	local full = run.towers ~= lastTowers
	lastTowers = run.towers
	for id in towers do
		if not run.towers[id] then
			HeroView._remove(id)
		end
	end
	for id, tower in run.towers do
		local view = towers[id]
		if not view then
			view = {
				heroId = tower.heroId,
				slot = tower.slot,
				swingAt = -100,
				moveTime = 1,
				stunUntil = 0,
				phase = tower.slot * 1.7,
				stride = 0,
				running = 0,
			}
			local at = SlotView.position(tower.slot)
			local board, _, anchor = Boards.create("Tower" .. id, at, UDim2.fromScale(7, 6), function()
				toggleSelection(id)
			end)
			view.board, view.anchor = board, anchor
			towers[id] = view
			buildModel(view, tower, if synced then "place" else nil)
		elseif view.level ~= tower.level or view.skin ~= tower.skin or view.driver ~= tower.driver then
			buildModel(view, tower, popFor(view, tower))
		end
		setHalo(view, tower.driver ~= nil)
		if full and (tower.stunnedLeft or 0) > 0.2 then
			HeroView.stun(id, tower.stunnedLeft)
		end
	end
	if full and (run.overdriveLeft or 0) > 0 then
		burningUntil = math.max(burningUntil, os.clock() + run.overdriveLeft)
	end
	synced = true
	HeroView.refreshSelection()
end

-- Where the hero is now: on its slot, or wherever a player walks it.
function HeroView.position(id): (Vector3?, any)
	local view = towers[id]
	return view and view.cframe.Position, view
end

function HeroView.each(action: (any, number) -> ())
	for id, view in towers do
		action(view, id)
	end
end

-- Turns the hero to its target and starts the attack move, faster when attacks follow each other quickly.
-- Returns the weapon tip, the seconds until the release and the pace (1 = unhurried).
function HeroView.attack(id, target: Vector3?): (Vector3?, number, number)
	local view = towers[id]
	if not view then
		return nil, 0, 1
	end
	local now = Effects.clock()
	local move = HeroMotion.get(view.heroId)
	local gap = now - view.swingAt
	view.moveTime = math.clamp(gap * 0.95, SHORTEST_MOVE, move.time)
	view.swingAt = now
	if target and not Possess.frame(id) then
		local from = view.cframe.Position
		local flat = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		if flat.Magnitude > 0.5 then
			view.cframe = CFrame.lookAlong(from, flat)
		end
	end
	local tip = (view.cframe * view.muzzle).Position
	return tip, view.moveTime * move.release, view.moveTime / move.time
end

-- The boss slammed the ground: chains, and no moving until they break.
function HeroView.stun(id, seconds: number)
	local view = towers[id]
	local now = os.clock()
	if not view or view.stunUntil > now then
		return
	end
	view.stunUntil = now + seconds
	HeroMoments.chains(function()
		return if towers[id] == view then view.shown else nil
	end, view.height, seconds)
end

function HeroView.overdrive(seconds: number)
	burningUntil = os.clock() + seconds
	for _, view in towers do
		HeroMoments.overdrive(view.cframe.Position, view.height)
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
			return size * 0.96, size * 1.06, math.sin(rise * math.pi / 2) * 6, rise * rise * math.pi * 2
		elseif a < 0.68 then
			local fall = (a - 0.55) / 0.13
			return 1.06, 1.2, 6 * (1 - fall * fall), 0
		end
		local land = (a - 0.68) / 0.32
		local wobble = math.cos(land * math.pi * 3) * (1 - land) ^ 2
		return 1 + 0.14 * wobble, 1 - 0.14 * wobble, 0, 0
	elseif kind == "possess" then
		local size = 0.86 + 0.14 * backOut(a)
		return size, size, 0, 0
	end
	if a < 0.3 then
		local fall = a / 0.3
		local height = if kind == "place" then 12 * (1 - fall * fall) else 1.8 * math.sin(fall * math.pi)
		return 0.97, 1.05, height, 0
	end
	local land = (a - 0.3) / 0.7
	local wobble = math.cos(land * math.pi * 3) * (1 - land) ^ 2
	return 1 + 0.13 * wobble, 1 - 0.13 * wobble, 0, 0
end

local function moveJoints(view, root, arm, wings, clock)
	for name, joint in view.joints do
		local turn
		if name == "ArmR" then
			turn = arm
		elseif name == "Orbit" then
			turn = CFrame.Angles(0, clock * 1.8, 0)
		else
			turn = CFrame.Angles(0, 0, (if name == "WingL" then -1 else 1) * wings)
		end
		joint.model:PivotTo(root * joint.rest * turn)
	end
end

-- A hero that a player walks around as: follow the live position and run.
local function follow(view, live: CFrame, moving: boolean, dt)
	local before = view.cframe.Position
	view.cframe = live
	view.shown = live
	view.away = true
	view.anchor.WorldPosition = live.Position
	view.running += ((if moving then 1 else 0) - view.running) * math.min(1, dt * 10)
	local stride = view.stride + (live.Position - before).Magnitude * STRIDE
	-- one step is pi radians
	if moving and math.floor(stride / math.pi) ~= math.floor(view.stride / math.pi) then
		HeroMoments.step(live.Position)
		Sound.play("step")
	end
	view.stride = stride
	if view.halo then
		GroundRing.place(view.halo, live.Position + Vector3.new(0, 0.2, 0), view.height * 0.46)
		GroundRing.turn(view.halo, os.clock() * 40)
	end
end

local function pose(view, now, clock, dt)
	view.shown = view.shown:Lerp(view.cframe, math.min(1, dt * 18))
	local idle = clock * 1.7 + view.phase
	local breathe = math.sin(idle)
	local body = CFrame.new(0, 0.05 + 0.05 * breathe, 0) * CFrame.Angles(0.012 * breathe, 0, 0)
	local arm = CFrame.Angles(math.sin(idle - 0.8) * 0.045, 0, 0)
	local wings = math.sin(clock * 3 + view.phase) * 0.16
	local t = (clock - view.swingAt) / view.moveTime
	if view.stunUntil > now then
		body, arm, wings = HeroMotion.stunned(clock)
	elseif t <= 1 then
		local moveBody, moveArm, moveWings = HeroMotion.get(view.heroId).pose(t, view.hanging)
		body *= moveBody
		arm = moveArm
		wings = moveWings or wings
	elseif clock - view.swingAt > REST_AFTER and not view.driver then
		view.cframe = facing(view.slot)
	end
	if view.running > 0.02 then
		local runBody, runArm, runWings = HeroMotion.run(view.stride, view.running)
		body = runBody * body
		if t > 1 then
			arm, wings = runArm, runWings
		end
	end
	local root = view.shown * body
	view.model:PivotTo(root)
	for _, ring in view.rings do
		ring.part.CFrame = view.shown * ring.rest
	end
	moveJoints(view, root, arm, wings, clock)
end

local function burn(view, on)
	if on and not view.flames and view.model.PrimaryPart then
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(0, view.height * 0.25, 0)
		at.Parent = view.model.PrimaryPart
		view.flames = Bursts.loop("fire", at, nil, view.height * 0.36, if Effects.isSlow() then 0.4 else 1)
	end
	if view.flames then
		view.flames.Enabled = on
	end
end

-- after a pop wrote the parts one by one, the sub models' pivots need putting back
local function settle(view)
	Squash.restore(view.squash, view.cframe)
	view.squash, view.shown = nil, view.cframe
	view.model.WorldPivot = view.cframe
	for _, joint in view.joints do
		joint.model.WorldPivot = view.cframe * joint.rest
	end
end

function HeroView.step()
	local now, clock = os.clock(), Effects.clock()
	local dt = math.min(now - lastStep, 0.1)
	lastStep = now
	frame += 1
	Effects.frame(dt)
	local slow = Effects.isSlow()
	local burning = now < burningUntil
	for id, view in towers do
		local live, moving = Possess.frame(id)
		if live then
			follow(view, live, moving == true, dt)
		elseif view.away then
			-- let go: back to its slot
			view.running, view.away = 0, false
			view.cframe = facing(view.slot)
			view.anchor.WorldPosition = view.cframe.Position
		end
		if view.burning ~= burning then
			view.burning = burning
			burn(view, burning)
		end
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
		if not slow or live or clock - view.swingAt < 1 or (frame + id) % 2 == 0 then
			pose(view, now, clock, if slow and not live then dt * 2 else dt)
		end
	end
end

-- The show that belongs to placing, an upgrade or the evolution.
function HeroView.celebrate(id, level: number)
	local position, view = HeroView.position(id)
	if not position then
		return
	end
	local color = HeroModels.COLORS[view.heroId]
	if level == 4 then
		HeroMoments.evolve(position, color, view.height, LANDS.evolve)
	elseif level == 1 then
		HeroMoments.place(position, color, LANDS.place)
	else
		HeroMoments.levelUp(position, color, view.height)
	end
end

return HeroView
