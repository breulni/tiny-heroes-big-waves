-- Draws the monsters the server simulates: moves them smoothly between snapshots, shows hits and hands the dead over.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.config.Maps)
local Monsters = require(Shared.config.Monsters)
local PathMath = require(Shared.PathMath)
local MonsterModels = require(Shared.models.MonsterModels)
local Players = game:GetService("Players")
local Comfort = require(script.Parent.Comfort)
local Detail = require(script.Parent.Detail)
local Effects = require(script.Parent.Effects)
local HealthBar = require(script.Parent.HealthBar)
local MonsterDeaths = require(script.Parent.MonsterDeaths)
local MonsterMoments = require(script.Parent.MonsterMoments)
local MonsterMotion = require(script.Parent.MonsterMotion)
local MonsterStatus = require(script.Parent.MonsterStatus)
local Sound = require(script.Parent.Sound)

local MonsterView = {}

local LOST_AFTER = 1.5 -- seconds missing from the snapshots before a monster is removed
local SNAP_FORWARD, SNAP_BACK = 10, 60 -- studs; being thrown back is shown as a flight
local THROW_TIME = 0.55
local SCALE = 1.3 -- normal monsters are drawn larger than built, so they read well on a phone
local HIT_TIME, HEAVY_TIME = 0.2, 0.5
local BOSS_BLINK = 0.7
local HIT_PAUSE = 0.4 -- burning monsters lose health every snapshot, don't let them blink nonstop
-- A hit tints a monster for a blink, never more than 45% so it keeps its own look. Roblox only draws a handful
-- of highlights, so a few of them take turns.
local FLASHES, FLASH_TIME = 5, 0.08
local FLASH, FLASH_HEAVY = Color3.fromRGB(255, 176, 90), Color3.fromRGB(255, 112, 40)
local ABREAST = 1.5 -- studs a monster walks beside the middle of the road: a horde, not a train
local SLOWED, HELD, SHIELDED, ENRAGED = 1, 2, 8, 16

local ELBOW = 3 -- studs a hero keeps free around itself: the horde flows past on both sides
local folder: Folder
local origin = Vector3.zero
local paths = {}
local monsters = {}
local lastSnapshotAt = 0
local lastTargets = {} -- where recently removed monsters were, for effects that arrive in the same batch

local templates = {}
local figures = 1 -- on a big map the camera is further away, so everyone is drawn larger
local function newModel(kind)
	if not templates[kind] then
		local model = MonsterModels.build(kind)
		local scale = (if Monsters[kind].boss then 1 else SCALE) * figures
		-- relative: the builder already scaled the mesh to the size of this monster
		model:ScaleTo(model:GetScale() * scale)
		templates[kind] = {
			model = model,
			color = MonsterModels.COLORS[kind],
			height = (model:GetAttribute("Height") or 4) * scale,
		}
	end
	local template = templates[kind]
	return template.model:Clone(), template.color, template.height
end

-- A mesh without its texture is a pale clay figure: fetch everyone who walks here before the first wave, bosses first.
local function warm(mapId: string)
	local roster = Maps.defs[mapId].monsters
	for _, kind in { roster.final, roster.mini, roster.basic, roster.fast, roster.tank } do
		local model = newModel(kind)
		pcall(ContentProvider.PreloadAsync, ContentProvider, { model })
		model:Destroy()
	end
end

-- The moving pieces with their resting pose, and every mesh with its texture for the way it dies.
local function anatomy(model)
	local joints, skins = {}, {}
	for _, item in model:GetDescendants() do
		if item:IsA("MeshPart") then
			table.insert(skins, { part = item, texture = item.TextureID, material = item.Material })
		elseif item:IsA("Model") then
			local kind, side = string.match(item.Name, "^(%a+)([LR])$")
			if kind then
				table.insert(joints, {
					model = item,
					kind = kind,
					side = if side == "L" then 1 else -1,
					rest = model:GetPivot():ToObjectSpace(item:GetPivot()),
				})
			end
		end
	end
	return joints, skins
end

local lights = {} -- { highlight, serial }
local nextLight = 0

local function flash(monster, heavy: boolean)
	if not Comfort.flash() or (Effects.isSlow() and not heavy) then
		return
	end
	nextLight = nextLight % FLASHES + 1
	local light = lights[nextLight]
	if not light or not light.highlight.Parent then
		local highlight = Instance.new("Highlight")
		highlight.Name = "HitTint"
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = Effects.folder()
		light = { highlight = highlight, serial = 0 }
		lights[nextLight] = light
	end
	light.serial += 1
	local serial, highlight = light.serial, light.highlight
	local color = if heavy then FLASH_HEAVY else FLASH
	highlight.FillColor, highlight.OutlineColor = color, color
	highlight.FillTransparency = if heavy then 0.55 else 0.65
	highlight.OutlineTransparency = if heavy then 0.4 else 0.7
	highlight.Adornee = monster.model
	highlight.Enabled = true
	Effects.after(FLASH_TIME, function()
		if light.serial == serial then
			highlight.Enabled = false
			highlight.Adornee = nil
		end
	end)
end

local function unflash(monster)
	for _, light in lights do
		if light.highlight.Adornee == monster.model then
			light.highlight.Enabled = false
			light.highlight.Adornee = nil
		end
	end
end

function MonsterView.reset(mapId: string?, arenaOrigin: Vector3?)
	for _, monster in monsters do
		MonsterStatus.clear(monster)
		monster.model:Destroy()
	end
	MonsterDeaths.clear()
	monsters, lastTargets, paths = {}, {}, {}
	if not mapId then
		return
	end
	origin = arenaOrigin :: Vector3
	local size = Maps.defs[mapId].figures or 1
	if size ~= figures then
		figures, templates = size, {}
	end
	task.spawn(warm, mapId)
	for i, points in Maps.defs[mapId].paths do
		paths[i] = PathMath.compile(points)
	end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Monsters"
		folder.Parent = workspace
		if not Detail.isLean() then
			-- a pale rim around the whole horde: it comes loose from dark ground and from each other
			local rim = Instance.new("Highlight")
			rim.Name = "Rim"
			rim.DepthMode = Enum.HighlightDepthMode.Occluded
			rim.FillColor = Color3.fromRGB(255, 236, 214)
			rim.FillTransparency = 0.74
			rim.OutlineColor = Color3.fromRGB(255, 232, 206)
			rim.OutlineTransparency = 0.25
			rim.Adornee = folder
			rim.Parent = Effects.folder()
			Detail.onLean(function()
				rim:Destroy()
			end)
		end
	end
end

function MonsterView.spawn(event)
	if monsters[event.id] or not paths[event.path] then
		return nil
	end
	local def = Monsters[event.kind]
	local model, color, height = newModel(event.kind)
	local gui, fill = HealthBar.create(model, height, def)
	local gait, stride = MonsterMotion.get(event.kind, def)
	local joints, skins = anatomy(model)
	for _, skin in skins do
		skin.part.Color = color:Lerp(Color3.new(1, 1, 1), 0.65)
	end
	local monster = {
		id = event.id,
		def = def,
		model = model,
		color = color,
		height = height,
		path = paths[event.path],
		dist = event.dist or 0,
		server = event.dist or 0,
		hp = 1,
		flags = 0,
		seen = os.clock(),
		gui = gui,
		fill = fill,
		phase = (event.id % 7) * 0.9,
		gait = gait,
		stride = stride,
		sidestep = 0,
		beside = if def.boss then 0 else ((event.id * 0.618) % 1 * 2 - 1) * ABREAST / math.sqrt(def.size),
		look = nil,
		skins = skins,
		hitAt = -100,
		hitPower = 0,
		stop = 0,
		joints = joints,
		act = nil,
	}
	monsters[event.id] = monster
	MonsterView._place(monster, Effects.clock())
	model.Parent = folder
	if event.parent and not def.flying then
		MonsterView.act(event.id, "crawl", 0.45)
		MonsterMoments.crawlOut(model:GetPivot().Position, color)
	end
	return monster
end

function MonsterView.get(id: number)
	return monsters[id]
end

function MonsterView.each(action: (any) -> ())
	for _, monster in monsters do
		action(monster)
	end
end

function MonsterView.position(id: number): Vector3?
	local target = MonsterView.target(id)
	return target and target.foot
end

local function describe(monster)
	local foot = monster.model:GetPivot().Position
	return {
		id = monster.id,
		foot = foot,
		centre = foot + Vector3.new(0, monster.height * 0.5, 0),
		height = monster.height,
		color = monster.color,
		boss = monster.def.boss,
		size = math.sqrt(monster.def.size),
		def = monster.def,
	}
end

-- What an effect needs to know about a monster, also shortly after it died.
function MonsterView.target(id: number)
	local monster = monsters[id]
	return if monster then describe(monster) else lastTargets[id]
end

function MonsterView.act(id: number, kind: string, seconds: number)
	local monster = monsters[id]
	if monster then
		monster.act = { kind = kind, at = Effects.clock(), time = seconds }
	end
end

-- Shows a blow landing: the monster lights up and is knocked back from where it came.
-- A power above 1 is a player's own blow: it lifts the monster off its feet.
-- stop = seconds the recoil holds still, for the blows of your own hero. The monster itself walks on.
function MonsterView.hit(id: number, power: number, from: Vector3?, stop: number?)
	local monster = monsters[id]
	if not monster then
		return
	end
	local now = Effects.clock()
	local since = now - monster.hitAt
	if
		(stop or 0) == 0
		and (
			(since < 0.08 and power <= monster.hitPower)
			or (monster.hitPower > 1 and since < HEAVY_TIME and power <= 1)
		)
	then
		return
	end
	monster.hitAt = now
	monster.hitPower = power
	monster.hitFrom = from
	monster.stop = stop or 0
	monster.flashed = true
	-- everybody shoots at a boss: blinking on every hit it would hardly show its own face
	if not monster.def.boss or power > 1 or now - (monster.tintedAt or 0) > BOSS_BLINK then
		monster.tintedAt = now
		flash(monster, power > 1)
	end
end

-- The ground shakes under everything around a heavy blow: monsters that were not hit stagger.
function MonsterView.stagger(spot: Vector3, radius: number)
	local now = Effects.clock()
	for _, monster in monsters do
		local away = monster.model:GetPivot().Position - spot
		if away.Magnitude < radius and now - monster.hitAt > HIT_TIME and not monster.def.flying then
			monster.hitAt, monster.hitPower, monster.hitFrom, monster.flashed = now, 0.5, spot, true
			monster.stop = 0
		end
	end
end

-- how: see MonsterDeaths.play; nil removes the monster without any show.
-- Returns what was removed and the seconds until the last blast of a boss.
function MonsterView.remove(id: number, how: any?)
	local monster = monsters[id]
	if not monster then
		return nil, 0
	end
	monsters[id] = nil
	local target = describe(monster)
	lastTargets[id] = target
	task.delay(1.5, function()
		if lastTargets[id] == target then
			lastTargets[id] = nil
		end
	end)
	MonsterStatus.clear(monster)
	unflash(monster)
	if not how then
		monster.model:Destroy()
		return target, 0
	end
	monster.gui:Destroy()
	how.fire = how.fire or bit32.band(monster.flags, 4) ~= 0
	return target, MonsterDeaths.play(monster, how)
end

local function readMonster(monster, data, offset, now)
	monster.server = buffer.readu16(data, offset + 2) / 100
	monster.seen = now
	local flags = buffer.readu8(data, offset + 5)
	local hp = buffer.readu8(data, offset + 4) / 255
	if flags ~= monster.flags then
		monster.flags = flags
		MonsterStatus.apply(monster)
	elseif hp == monster.hp then
		return
	end
	-- the blow itself is shown by MonsterView.hit; this covers damage over time
	if hp < monster.hp and Effects.clock() - monster.hitAt > HIT_PAUSE then
		MonsterView.hit(monster.id, 0.25)
	end
	if hp < 1 then
		monster.gui.Enabled = true
	end
	monster.hp = hp
	HealthBar.set(monster.fill, hp, bit32.band(flags, SHIELDED) ~= 0)
end

function MonsterView.applySnapshot(data: buffer, runId: number)
	if buffer.len(data) < 3 or buffer.readu16(data, 0) ~= runId % 65536 then
		return
	end
	local now = os.clock()
	lastSnapshotAt = now
	for i = 1, buffer.readu8(data, 2) do
		local offset = 3 + (i - 1) * 6
		local monster = monsters[buffer.readu16(data, offset)]
		if monster then
			readMonster(monster, data, offset, now)
		end
	end
end

local function hitPose(monster, clock)
	local heavy = monster.hitPower > 1
	local time = if heavy then HEAVY_TIME else HIT_TIME
	local age = clock - monster.hitAt
	if monster.stop > 0 then
		-- knocked back in the very frame of the hit, held there, and only then eased out
		age = time * 0.3 + math.max(age - monster.stop, 0)
	end
	local t = age / time
	if t >= 1 then
		monster.flashed = false
		return CFrame.identity, Vector3.zero
	end
	local kick = (
		if heavy
			then math.sin(math.sqrt(math.min(t, 1)) * math.pi)
			else math.sin(math.min(t * 1.6, 1) * math.pi)
	) * monster.hitPower
	if monster.def.boss then
		kick *= 0.3
	end
	local push = Vector3.zero
	if monster.hitFrom then
		local away = (monster.model:GetPivot().Position - monster.hitFrom) * Vector3.new(1, 0, 1)
		push = if away.Magnitude > 0.1 then away.Unit * kick * (if heavy then 2 else 1.1) else push
	end
	if heavy then
		push += Vector3.new(0, kick * 1.2, 0)
	end
	return CFrame.Angles(kick * 0.4, 0, 0), push
end

local function footstep(monster, s, position)
	local step = math.floor(s / math.pi + 0.5)
	if monster.step ~= step then
		if monster.step then
			MonsterMoments.footstep(position, monster.def.boss == "final")
			Sound.play("stomp")
		end
		monster.step = step
	end
end

local heroes = {} -- where the heroes of the players stand, once per frame
local function gatherHeroes()
	table.clear(heroes)
	for _, player in Players:GetPlayers() do
		local character = player:GetAttribute("Hero") and player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(heroes, root.Position)
		end
	end
end

-- How far sideways this one steps to walk around a hero. Only on the screen: for the server it stays on its path.
local function around(monster, spot: Vector3, along: Vector3): number
	if monster.def.boss or monster.def.flying then
		return 0
	end
	local room = ELBOW + monster.def.size * 0.5
	local shift = 0
	for _, hero in heroes do
		local to = spot - hero
		local ahead = to.X * along.X + to.Z * along.Z
		local across = -to.X * along.Z + to.Z * along.X
		if math.abs(ahead) < room then
			local need = math.sqrt(room * room - ahead * ahead) - math.abs(across)
			if need > 0 then
				shift += if across >= 0 then need else -need
			end
		end
	end
	return shift
end

function MonsterView._place(monster, clock)
	local x, z, dx, dz = PathMath.at(monster.path, monster.dist)
	local direction = Vector3.new(dx, 0, dz)
	monster.look = if monster.look then monster.look:Lerp(direction, 0.18) else direction
	local look = if monster.look.Magnitude > 0.05 then monster.look else direction

	local lift, tilt, swing = 0, CFrame.identity, 0
	local s = monster.dist * monster.stride + monster.phase
	if bit32.band(monster.flags, HELD) == 0 then
		lift, tilt, swing = monster.gait(s)
	end
	local raise = nil
	local act = monster.act
	if act then
		local a = (clock - act.at) / act.time
		if a >= 1 then
			monster.act = nil
		else
			local offset, arms = MonsterMotion.act(act.kind, math.max(a, 0), monster.height)
			tilt *= offset
			raise, swing = arms, swing * 0.3
		end
	end
	local push = Vector3.zero
	if monster.flashed then
		local jerk
		jerk, push = hitPose(monster, clock)
		tilt *= jerk
	end
	if monster.thrownAt then
		local a = (clock - monster.thrownAt) / THROW_TIME
		if a >= 1 then
			monster.thrownAt = nil
		else
			lift += math.sin(a * math.pi) * 3.5
			tilt *= CFrame.Angles(math.sin(a * math.pi) * 0.7, 0, 0)
		end
	end

	local y = lift + (if monster.def.flying then Maps.FLY_HEIGHT else 0)
	local along = if look.Magnitude > 0.05 then look.Unit else Vector3.xAxis
	local ground = origin + Vector3.new(x - along.Z * monster.beside, 0, z + along.X * monster.beside)
	monster.sidestep += (around(monster, ground, along) - monster.sidestep) * 0.2
	ground += Vector3.new(-along.Z, 0, along.X) * monster.sidestep
	local frame = CFrame.lookAlong(ground + push + Vector3.new(0, y, 0), look) * tilt
	monster.model:PivotTo(frame)
	local flap = math.sin(clock * 14 + monster.phase) * 0.75
	for _, joint in monster.joints do
		local kind, side = joint.kind, joint.side
		local turn = if kind == "Leg"
			then CFrame.Angles(swing * side, 0, 0)
			elseif kind == "Arm" then CFrame.Angles(raise or 0.15 - swing * side * 0.8, 0, 0)
			else CFrame.Angles(0, 0, -flap * side)
		joint.model:PivotTo(frame * joint.rest * turn)
	end
	MonsterStatus.follow(monster, frame.Position, clock)
	if monster.def.boss and not act then
		footstep(monster, s, ground)
	end
end

local function advance(monster, dt, real, speed, clock)
	-- Guess the movement between snapshots, then glide toward what the server says.
	if bit32.band(monster.flags, HELD) == 0 then
		local factor = if bit32.band(monster.flags, SLOWED) ~= 0 then 0.7 else 1
		if bit32.band(monster.flags, ENRAGED) ~= 0 and monster.def.enrage then
			factor *= monster.def.enrage.speed
		end
		local pace = monster.def.speed * factor * speed
		monster.server += pace * real
		monster.dist += pace * dt
	end
	local gap = monster.server - monster.dist
	if gap > SNAP_FORWARD or gap < -SNAP_BACK then
		monster.dist = monster.server
		return
	end
	if gap < -7 and not monster.thrownAt and not monster.def.boss then
		monster.thrownAt = clock
	end
	monster.dist += gap * math.min(1, dt * 7)
end

function MonsterView.step(real: number, speed: number)
	local clock = Effects.clock()
	local dt = real * Effects.timeScale()
	gatherHeroes()
	for id, monster in monsters do
		-- Snapshots do arrive but this one is no longer in them. A frozen app or lost packets don't count.
		if lastSnapshotAt - monster.seen > LOST_AFTER then
			MonsterView.remove(id)
			continue
		end
		advance(monster, dt, real, speed, clock)
		MonsterView._place(monster, clock)
	end
end

return MonsterView
