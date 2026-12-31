-- Draws the heroes of a run: building, pops, attack moves, and the ones that players walk around as.
local Shared = game:GetService("ReplicatedStorage").Shared
local HeroStats = require(Shared.HeroStats)
local HeroModels = require(Shared.models.HeroModels)
local Maps = require(Shared.config.Maps)
local Store = require(script.Parent.Parent.Store)
local Boards = require(script.Parent.Boards)
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local GroundRing = require(script.Parent.GroundRing)
local HeroMoments = require(script.Parent.HeroMoments)
local HeroMotion = require(script.Parent.HeroMotion)
local HeroMoves = require(script.Parent.HeroMoves)
local Possess = require(script.Parent.Possess)
local SlotView = require(script.Parent.SlotView)
local Sound = require(script.Parent.Sound)
local Squash = require(script.Parent.Squash)

local HeroView = {}

local REST_AFTER = 4 -- seconds without attacking before a hero looks around, or turns back to the camera
local WATCH = 1.5 -- times its range: how far a hero looks for monsters
local CROWD = 14 -- with more heroes than this, resting ones move every other frame and extras are left out
local FAR = 190 -- studs from the camera at which the extras are too small to see
local VICTORY_AFTER = 1.5 -- seconds, together with the light around the crystal
-- Models are drawn larger than built, so they read well on a phone.
local SCALE = { 1.84, 1.72, 1.6, 1.38 }
local DRIVEN_SCALE = 1.14
local STRIDE = 0.42 -- radians of run cycle per stud
local CRYSTAL = Color3.fromRGB(80, 200, 255)

local folder: Folder
local towers = {} -- [towerId] = view
local figures = 1 -- as in MonsterView: larger on a big map, where the camera is further away; the hero you walk with is close by
local placing = false
local synced = false -- heroes that already stand when you join a run don't pop
local burningUntil = 0 -- overdrive, on os.clock
local lastTowers = nil -- a full state brings a new list; the small updates in between repeat the old one
local lastStep = 0
local frame = 0
local phase = nil -- of the run
local heroCount = 0
local monsterSpots, monstersAt = {}, 0
local ringed: number? = nil -- the hero whose range is shown
local moved, frames = {}, {} -- every part of every hero that moves this frame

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
	HeroMoments.forget(view)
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
	synced, burningUntil, lastTowers, phase = false, 0, nil, nil
	figures = mapId and Maps.defs[mapId].figures or 1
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
	local view = tower and towers[tower.id]
	ringed = nil
	if view and not driving then
		ringed = tower.id
		SlotView.ring(view.cframe.Position, view.range)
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

-- The weapon of a hero that a player became draws a line through the air.
local function weaponTrail(view, color)
	local arm = view.joints.ArmR
	local mesh = arm and arm.model:FindFirstChildWhichIsA("BasePart")
	if not mesh or view.pole == 0 then
		return
	end
	local up = math.sign(view.pole)
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = Vector3.new(0, mesh.Size.Y * 0.48 * up, 0)
	bottom.Position = Vector3.new(0, mesh.Size.Y * 0.3 * up, 0)
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color)
	trail.Transparency = NumberSequence.new(0.45, 1)
	trail.Lifetime = 0.16
	trail.LightEmission, trail.LightInfluence = 1, 0
	top.Parent, bottom.Parent, trail.Parent = mesh, mesh, mesh
end

local JOINTS = { "ArmR", "LimbR", "ArmL", "LegL", "LegR", "WingL", "WingR", "Orbit" }

local function buildModel(view, tower, pop: string?)
	local cframe = if view.model then view.cframe else facing(tower.slot)
	if view.model then
		HeroMoments.forget(view)
		view.model:Destroy()
	end
	local model = HeroModels.build(tower.heroId, tower.level, tower.skin)
	local scale = SCALE[tower.level] * (if tower.driver then DRIVEN_SCALE else figures)
	model:ScaleTo(model:GetScale() * scale)
	model:PivotTo(cframe)
	model.Parent = folder
	view.model, view.cframe, view.shown = model, cframe, cframe
	view.level, view.skin, view.driver = tower.level, tower.skin, tower.driver
	view.height = (model:GetAttribute("Height") or 5) * scale
	view.joints, view.meshes = {}, {}
	view.side, view.extraTurn, view.pole, view.reach = 1, 0, 0, nil
	view.winged = model:FindFirstChild("WingL") ~= nil
	for _, name in JOINTS do
		local joint = model:FindFirstChild(name)
		if joint then
			if name == "ArmR" then
				HeroMotion.grip(view, joint, cframe)
			end
			view.joints[name] = {
				model = joint,
				rest = cframe:ToObjectSpace(joint:GetPivot()),
				turn = CFrame.identity,
			}
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("MeshPart") then
			table.insert(view.meshes, item)
		end
	end
	-- the rings of the form stay flat on the ground while the body leans; a walking hero has its own ring of light
	view.rings = {}
	for _, item in model:GetChildren() do
		if item:IsA("Part") and item.Shape == Enum.PartType.Cylinder then
			item:SetAttribute("Ring", true)
			item.Transparency = if tower.driver then 1 else item.Transparency
			table.insert(view.rings, { part = item, rest = cframe:ToObjectSpace(item.CFrame) })
			-- a champion stands on dark stone with a ring of light, not on a glowing plate
			if item.Material == Enum.Material.Neon then
				local light = GroundRing.create("Light", item.Color, 1.6)
				GroundRing.place(light, item.Position + Vector3.new(0, 0.16, 0), item.Size.Y * 0.5)
				light:SetAttribute("Ring", true)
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
	view.color = HeroModels.COLORS[tower.heroId]
	view.range = HeroStats.form(tower.heroId, tower.level, tower.trait).range
	if tower.driver then
		weaponTrail(view, view.color)
	end
	local muzzle = model.PrimaryPart and model.PrimaryPart:FindFirstChild("Muzzle")
	view.muzzle = if muzzle then muzzle.Position else Vector3.new(0, view.height * 0.6, -2)
	view.flames, view.burning = nil, nil
	view.rig, view.stretched, view.root = Squash.capture(model, view.joints), false, Vector3.zero
	view.move, view.cue = nil, nil -- the grip may be different now
	view.popAt, view.turnRate, view.ringsAt = Effects.clock(), 18, nil
	if pop then
		HeroMotion.start(view, HeroMoves.moments[pop], nil, true)
		if pop == "place" then
			HeroMoments.meteor(view, view.color, HeroMoves.LANDS.place)
		end
	end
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
		return if tower.driver then "possess" else "release"
	elseif view.level == tower.level then
		return nil
	end
	return if tower.level == 4 then "evolve" else "upgrade"
end

-- The run goes from fighting to resting, or ends: every hero answers in its own way, one after the other.
local function onPhase(new)
	local old = phase
	phase = new
	if old == nil or old == new then
		return
	end
	for _, view in towers do
		local turn = (view.slot * 0.37) % 1
		view.mood = nil
		if new == "prep" and not view.driver then
			HeroMotion.later(view, HeroMoves.flourishes[view.heroId], 0.25 + turn * 0.7)
		elseif new == "won" then
			HeroMotion.later(view, HeroMoves.moments.victory, VICTORY_AFTER + turn * 0.5)
			view.moodAt, view.nextMood = Effects.clock() + VICTORY_AFTER + turn * 0.5 + 1, 1
		elseif new == "lost" then
			view.moodAt, view.nextMood = Effects.clock() + 0.3 + turn, -1
		end
	end
end

-- Makes the scene match the server's list of towers.
function HeroView.sync(run)
	local full = run.towers ~= lastTowers
	lastTowers = run.towers
	heroCount = 0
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
				stunUntil = 0,
				phase = tower.slot * 1.7,
				lookAt = 0,
				restlessAt = Effects.clock() + 5 + tower.slot % 7,
			}
			HeroMotion.attach(view)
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
		heroCount += 1
		setHalo(view, tower.driver ~= nil)
		if full and (tower.stunnedLeft or 0) > 0.2 then
			HeroView.stun(id, tower.stunnedLeft)
		end
	end
	if full and (run.overdriveLeft or 0) > 0 then
		burningUntil = math.max(burningUntil, os.clock() + run.overdriveLeft)
	end
	synced = true
	onPhase(run.phase)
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

local function turnTo(view, target: Vector3): number
	local from = view.cframe.Position
	local flat = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	if flat.Magnitude > 0.5 then
		view.cframe = CFrame.lookAlong(from, flat)
	end
	return flat.Magnitude
end

-- Turns the hero to its target and starts the next move of its combo, faster when attacks follow each other
-- quickly. Without a target it is the STRIKE of a player.
-- Returns the weapon tip, the seconds until the release and the pace (1 = unhurried).
function HeroView.attack(id, target: Vector3?): (Vector3?, number, number)
	local view = towers[id]
	if not view then
		return nil, 0, 1
	end
	HeroMotion.actor = view
	view.turnRate = 18
	if not target then
		view.room = 1
		return (view.cframe * CFrame.new(view.muzzle)).Position, HeroMotion.strike(view), 1
	end
	if view.driver then
		view.room = 0.3 -- walking around, only a player's own blow lunges
	elseif Possess.frame(id) then
		Possess.face(id, target)
		view.room = if view.moving
			then 0.15
			else math.clamp(((target - view.cframe.Position).Magnitude - 4) / 8, 0.15, 1)
	else
		view.room = math.clamp((turnTo(view, target) - 4) / 8, 0.15, 1)
	end
	local wind, pace = HeroMotion.attack(view)
	local tip = if view.move then HeroMotion.muzzle(view, wind) else view.muzzle
	return view.cframe * tip, wind, pace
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
		HeroMotion.later(view, HeroMoves.moments.possess, 0)
	end
end

-- A hero that walks, by itself or with a player: follow the live position and run.
local function follow(view, live: CFrame, moving: boolean, dt)
	local before = view.cframe
	view.cframe, view.shown = live, live
	view.away = true
	view.anchor.WorldPosition = live.Position
	view.running += ((if moving then 1 else 0) - view.running) * math.min(1, dt * 10)
	-- how fast it turns, for leaning into the curve
	local turned = before.LookVector:Cross(live.LookVector).Y / math.max(dt, 0.001)
	view.turning += (turned - view.turning) * math.min(1, dt * 9)
	if moving and not view.moving and view.driver then
		HeroMoments.touch(live.Position, false)
		view.dashUntil = Effects.clock() + 0.24
	end
	view.moving = moving
	local stride = view.stride + (live.Position - before.Position).Magnitude * STRIDE
	-- one step is pi radians
	if moving and math.floor(stride / math.pi) ~= math.floor(view.stride / math.pi) then
		HeroMoments.step(live.Position)
		if view.driver then
			Sound.play("step")
		end
	end
	view.stride = stride
	if view.halo then
		GroundRing.place(view.halo, live.Position + Vector3.new(0, 0.2, 0), view.height * 0.46)
		GroundRing.turn(view.halo, os.clock() * 40)
	end
end

-- Everything that belongs to a certain moment of the current move: light, dust, after images.
local function accents(view, clock, fancy)
	local move = view.move
	if move then
		local pace = view.moveTime / move.time
		local t = (clock - view.moveAt) / pace
		local arcs = move.arcs
		while arcs[view.arcAt] and t >= arcs[view.arcAt].at do
			HeroMoments.arc(view, arcs[view.arcAt], view.color, pace)
			view.arcAt += 1
		end
		if move.touch and not view.touched and t >= move.touch then
			view.touched = true
			if fancy then
				HeroMoments.touch(view.shown.Position, move.big == true)
			end
		end
		if not fancy then
			return
		end
		if move.orbit and not view.orbited then
			view.orbited = true
			HeroMoments.orbit(view, view.color, view.moveTime * 0.6)
		end
		local ghosts = move.ghosts
		if ghosts and t >= ghosts[1] and t <= ghosts[2] and t >= view.ghostAt then
			view.ghostAt = t + (ghosts[2] - ghosts[1]) / 3
			HeroMoments.ghost(view, view.color)
		end
		local skid = move.skid
		if skid and t >= skid[1] and t <= skid[2] and t >= view.ghostAt then
			view.ghostAt = t + 0.06
			HeroMoments.skid(view.shown * Vector3.new(view.root.X, 0, view.root.Z))
		end
	elseif view.dashUntil and clock < view.dashUntil and clock >= view.ghostAt then
		view.ghostAt = clock + 0.07
		HeroMoments.ghost(view, CRYSTAL)
	end
end

local function pose(view, clock, now, dt, fancy)
	if view.shown ~= view.cframe then
		local shown = view.shown:Lerp(view.cframe, math.min(1, dt * view.turnRate))
		if
			shown.LookVector:Dot(view.cframe.LookVector) > 0.99995
			and (shown.Position - view.cframe.Position).Magnitude < 0.02
		then
			shown = view.cframe
		end
		view.shown = shown
	end
	if view.ringsAt ~= view.shown then
		view.ringsAt = view.shown
		for _, ring in view.rings do
			table.insert(moved, ring.part)
			table.insert(frames, view.shown * ring.rest)
		end
	end
	if view.nextMood and clock >= view.moodAt then
		view.mood, view.nextMood = view.nextMood, nil
	end
	HeroMotion.sample(view, clock, now, dt)
	local channels = view.pose
	for name, joint in view.joints do
		joint.turn = if name == "Orbit"
			then CFrame.Angles(0, clock * 1.8, 0)
			else HeroMotion.joint(view, name, channels)
	end
	local body = HeroMotion.body(view, channels)
	view.root = body.Position
	local root = view.shown * body
	local wide, tall = HeroMotion.stretch(channels)
	if fancy and (math.abs(tall - 1) > 0.004 or math.abs(wide - 1) > 0.004) then
		view.stretched = true
		Squash.stretch(view.rig, view.joints, root, wide, tall, moved, frames)
	else
		if view.stretched then
			view.stretched = false
			Squash.restore(view.rig)
		end
		Squash.write(view.rig, view.joints, root, moved, frames)
	end
	accents(view, clock, fancy)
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

-- Four times a second is enough to know where the monsters are.
local function spotMonsters(now)
	if now - monstersAt < 0.25 then
		return
	end
	monstersAt = now
	table.clear(monsterSpots)
	local monsters = workspace:FindFirstChild("Monsters")
	for _, model in monsters and monsters:GetChildren() or {} do
		local part = model:IsA("Model") and model.PrimaryPart
		if part then
			table.insert(monsterSpots, part.Position)
		end
	end
end

-- A hero without work follows the nearest monster with its eyes, or turns back to the camera and gets restless.
local function lookAround(view, clock)
	if clock < view.lookAt or clock - view.attackAt < REST_AFTER or HeroMotion.playing(view) then
		return
	end
	view.lookAt = clock + 0.4
	local here = view.cframe.Position
	local nearest, best = nil, view.range * WATCH
	for _, spot in monsterSpots do
		local distance = (spot - here).Magnitude
		if distance < best then
			nearest, best = spot, distance
		end
	end
	view.turnRate = 6
	if nearest then
		turnTo(view, nearest)
		return
	end
	view.cframe = facing(view.slot)
	if clock > view.restlessAt and heroCount <= CROWD and not view.mood then
		if view.restlessAt > 0 and not view.cue then
			HeroMotion.start(view, HeroMoves.flourishes[view.heroId])
		end
		view.restlessAt = clock + 9 + math.random() * 12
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
	local resting = if slow then 3 elseif heroCount > CROWD then 2 else 1
	local camera = workspace.CurrentCamera.CFrame.Position
	spotMonsters(now)
	table.clear(moved)
	table.clear(frames)
	for id, view in towers do
		local live, moving = Possess.frame(id)
		if live then
			follow(view, live, moving == true, dt)
			if ringed == id then
				SlotView.ring(live.Position, view.range)
			end
		else
			if view.away then
				-- let go: back to its slot
				view.running, view.away, view.moving, view.lean, view.turning = 0, false, false, 0, 0
				view.cframe = facing(view.slot)
				view.anchor.WorldPosition = view.cframe.Position
			end
			lookAround(view, clock)
		end
		if view.burning ~= burning then
			view.burning = burning
			burn(view, burning)
		end
		-- heroes at rest are not worth every frame when there are many, or when the phone is slow
		local busy = view.move ~= nil or view.driver ~= nil or view.moving or view.cheer ~= 0
		if busy or (frame + id) % resting == 0 then
			local near = (camera - view.cframe.Position).Magnitude < FAR
			local fancy = view.busyUntil > clock
				or (not slow and near and (view.driver ~= nil or heroCount <= CROWD))
			pose(view, clock, now, if busy then dt else dt * resting, fancy)
		end
	end
	if #moved > 0 then
		workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- The show that belongs to placing, an upgrade or the evolution, timed to the landing of the model.
function HeroView.celebrate(id, level: number)
	local view = towers[id]
	if not view then
		return
	end
	local kind = if level == 4 then "evolve" elseif level == 1 then "place" else "upgrade"
	local land = math.max(0, view.popAt + HeroMoves.LANDS[kind] - Effects.clock())
	if kind == "evolve" then
		HeroMoments.evolve(view, view.color, land)
	elseif kind == "place" then
		HeroMoments.place(view, view.color, land)
	else
		HeroMoments.levelUp(view, view.color, land)
	end
end

return HeroView
