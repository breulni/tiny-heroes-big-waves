-- Draws the monsters the server simulates. Moves them smoothly between snapshots and shows health bars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.config.Maps)
local Monsters = require(Shared.config.Monsters)
local PathMath = require(Shared.PathMath)
local MonsterModels = require(Shared.models.MonsterModels)
local Effects = require(script.Parent.Effects)
local MonsterMotion = require(script.Parent.MonsterMotion)
local Squash = require(script.Parent.Squash)

local MonsterView = {}

local LOST_AFTER = 1.5 -- seconds missing from the snapshots before a monster is removed
local SNAP_DISTANCE = 10
local SCALE = 1.3 -- normal monsters are drawn larger than built, so they read well on a phone
local HIT_TIME = 0.22
local HIT_PAUSE = 0.4 -- burning monsters lose health every snapshot, don't let them blink nonstop
local MAX_DYING = 10

local folder: Folder
local origin = Vector3.zero
local paths = {}
local monsters = {}
local dying = {} -- models playing their defeat tumble
local dyingCount = 0
local lastSnapshotAt = 0
local lastPositions = {} -- where recently removed monsters were, for effects that arrive in the same batch

local templates = {}
local function newModel(kind)
	if not templates[kind] then
		local model = MonsterModels.build(kind)
		local scale = if Monsters[kind].boss then 1 else SCALE
		model:ScaleTo(scale)
		templates[kind] = {
			model = model,
			color = MonsterModels.COLORS[kind],
			height = (model:GetAttribute("Height") or 4) * scale,
		}
	end
	local template = templates[kind]
	return template.model:Clone(), template.color, template.height
end

local WHITE = Color3.new(1, 1, 1)

-- The moving pieces with their resting pose, and every mesh with its texture for the hit flash.
local function anatomy(model)
	local joints, skins = {}, {}
	for _, item in model:GetDescendants() do
		if item:IsA("MeshPart") then
			item.Color = WHITE
			table.insert(skins, { part = item, texture = item.TextureID })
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

-- Without its texture a mesh shows its plain white colour.
local function flash(monster, on)
	if monster.white == on then
		return
	end
	monster.white = on
	for _, skin in monster.skins do
		skin.part.TextureID = if on then "" else skin.texture
	end
end

local function healthColor(hp)
	if hp > 0.55 then
		return Color3.fromRGB(105, 220, 95)
	elseif hp > 0.28 then
		return Color3.fromRGB(255, 200, 50)
	end
	return Color3.fromRGB(255, 90, 70)
end

local function healthBar(model, height, def)
	local boss = def.boss
	local gui = Instance.new("BillboardGui")
	gui.Name = "Health"
	gui.Size = if boss == "final"
		then UDim2.fromScale(14, 3.2)
		elseif boss then UDim2.fromScale(10, 2.6)
		else UDim2.fromScale(3.6, 0.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + (if boss then 2.2 else 1), 0)
	gui.AlwaysOnTop = true
	gui.Enabled = boss ~= nil
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0, if boss then 0.55 else 0)
	back.Size = UDim2.fromScale(1, if boss then 0.45 else 1)
	back.BackgroundColor3 = Color3.fromRGB(38, 40, 66)
	back.BorderSizePixel = 0
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Position = UDim2.fromScale(0.03, 0.18)
	fill.Size = UDim2.fromScale(0.94, 0.64)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = if boss then Color3.fromRGB(255, 120, 60) else healthColor(1)
	fill.Parent = back
	back.Parent = gui
	if boss then
		local name = Instance.new("TextLabel")
		name.Name = "Title"
		name.Size = UDim2.fromScale(1, 0.55)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.FredokaOne
		name.TextScaled = true
		name.Text = def.name
		name.TextColor3 = if boss == "final"
			then Color3.fromRGB(255, 215, 80)
			else Color3.fromRGB(255, 255, 255)
		name.TextStrokeTransparency = 0
		name.TextStrokeColor3 = Color3.fromRGB(45, 20, 40)
		name.Parent = gui
	end
	gui.Adornee = model.PrimaryPart
	gui.Parent = model
	return gui, fill
end

local function clearDying()
	for model in dying do
		model:Destroy()
	end
	dying, dyingCount = {}, 0
end

function MonsterView.reset(mapId: string?, arenaOrigin: Vector3?)
	for _, monster in monsters do
		monster.model:Destroy()
	end
	clearDying()
	monsters, lastPositions, paths = {}, {}, {}
	if not mapId then
		return
	end
	origin = arenaOrigin :: Vector3
	for i, points in Maps.defs[mapId].paths do
		paths[i] = PathMath.compile(points)
	end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Monsters"
		folder.Parent = workspace
	end
end

function MonsterView.spawn(event)
	if monsters[event.id] or not paths[event.path] then
		return
	end
	local def = Monsters[event.kind]
	local model, color, height = newModel(event.kind)
	local gui, fill = healthBar(model, height, def)
	local gait, stride = MonsterMotion.get(event.kind, def)
	local joints, skins = anatomy(model)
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
		look = nil,
		skins = skins,
		hitAt = -100,
		joints = joints,
	}
	monsters[event.id] = monster
	MonsterView._place(monster, os.clock())
	model.Parent = folder
end

function MonsterView.position(id: number): Vector3?
	local monster = monsters[id]
	if monster then
		return monster.model:GetPivot().Position
	end
	return lastPositions[id]
end

-- The defeated model flies up, spins and shrinks. Bosses shudder and topple first.
local function tumble(monster)
	local model = monster.model
	local boss = monster.def.boss ~= nil
	if not boss and (dyingCount >= MAX_DYING or Effects.isSlow()) then
		model:Destroy()
		return
	end
	monster.gui:Destroy()
	local start = model:GetPivot()
	local list = Squash.capture(model)
	local side = if monster.id % 2 == 0 then 1 else -1
	dying[model] = true
	dyingCount += 1
	Effects.animate(if boss then 1.3 else 0.4, function(a)
		if not dying[model] then
			return false
		end
		if a >= 1 then
			dying[model] = nil
			dyingCount -= 1
			model:Destroy()
		elseif boss then
			local shake = math.sin(a * 60) * (1 - a) * 0.6
			local fall = math.max(0, a - 0.4) / 0.6
			local size = 1 - fall ^ 3 * 0.85
			Squash.apply(
				list,
				start * CFrame.new(shake, 0, 0) * CFrame.Angles(0, 0, side * fall * fall * 1.4),
				size * (1 + fall * 0.2),
				size
			)
		else
			local size = 1 - a * a * 0.8
			local pop = 1 + math.sin(math.min(a * 3, 1) * math.pi) * 0.45
			Squash.apply(
				list,
				start
					* CFrame.new(0, math.sin(a * math.pi * 0.8) * 4, a * 2.5)
					* CFrame.Angles(a * 4, side * a * 3, side * a * 2),
				size * pop,
				size / pop
			)
		end
		return true
	end)
end

-- quiet: vanish without the defeat animation
function MonsterView.remove(id: number, quiet: boolean?)
	local monster = monsters[id]
	if not monster then
		return nil
	end
	monsters[id] = nil
	local position = monster.model:GetPivot().Position
	lastPositions[id] = position
	task.delay(1, function()
		lastPositions[id] = nil
	end)
	if quiet then
		monster.model:Destroy()
	else
		tumble(monster)
	end
	return monster, position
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
			monster.server = buffer.readu16(data, offset + 2) / 100
			monster.flags = buffer.readu8(data, offset + 5)
			monster.seen = now
			local hp = buffer.readu8(data, offset + 4) / 255
			if hp ~= monster.hp then
				if hp < monster.hp and now - monster.hitAt > HIT_PAUSE then
					monster.hitAt = now
					monster.flashed = true
					flash(monster, true)
				end
				monster.hp = hp
				monster.fill.Size = UDim2.fromScale(0.94 * hp, 0.64)
				if not monster.def.boss then
					monster.fill.BackgroundColor3 = healthColor(hp)
				end
				monster.gui.Enabled = true
			end
		end
	end
end

function MonsterView._place(monster, clock)
	local x, z, dx, dz = PathMath.at(monster.path, monster.dist)
	local direction = Vector3.new(dx, 0, dz)
	monster.look = if monster.look then monster.look:Lerp(direction, 0.18) else direction
	local look = if monster.look.Magnitude > 0.05 then monster.look else direction

	local lift, tilt, swing = 0, CFrame.identity, 0
	if bit32.band(monster.flags, 2) == 0 then
		lift, tilt, swing = monster.gait(monster.dist * monster.stride + monster.phase)
	end

	-- hit: jerk backwards, squash the body and flash it
	if monster.flashed then
		local t = (clock - monster.hitAt) / HIT_TIME
		local kick = if t < 1 then math.sin(t * math.pi) else 0
		if monster.def.boss then
			kick *= 0.35
		end
		tilt *= CFrame.Angles(kick * 0.35, 0, 0)
		if t >= 0.4 then
			flash(monster, false)
		end
		if t >= 1 then
			monster.flashed = false
		end
	end

	local y = lift + (if monster.def.flying then Maps.FLY_HEIGHT else 0)
	local frame = CFrame.lookAlong(origin + Vector3.new(x, y, z), look) * tilt
	monster.model:PivotTo(frame)
	local flap = math.sin(clock * 14 + monster.phase) * 0.75
	for _, joint in monster.joints do
		local kind, side = joint.kind, joint.side
		local turn = if kind == "Leg"
			then CFrame.Angles(swing * side, 0, 0)
			elseif kind == "Arm" then CFrame.Angles(0.15 - swing * side * 0.8, 0, 0)
			else CFrame.Angles(0, 0, -flap * side)
		joint.model:PivotTo(frame * joint.rest * turn)
	end
end

function MonsterView.step(dt: number, speed: number)
	local clock = os.clock()
	for id, monster in monsters do
		-- Snapshots do arrive but this one is no longer in them. A frozen app or lost packets don't count.
		if lastSnapshotAt - monster.seen > LOST_AFTER then
			MonsterView.remove(id, true)
			continue
		end
		-- Guess the movement between snapshots, then glide toward what the server says.
		if bit32.band(monster.flags, 2) == 0 then
			local factor = if bit32.band(monster.flags, 1) ~= 0 then 0.7 else 1
			local moved = monster.def.speed * factor * speed * dt
			monster.server += moved
			monster.dist += moved
		end
		local gap = monster.server - monster.dist
		if math.abs(gap) > SNAP_DISTANCE then
			monster.dist = monster.server
		else
			monster.dist += gap * math.min(1, dt * 7)
		end
		MonsterView._place(monster, clock)
	end
end

return MonsterView
