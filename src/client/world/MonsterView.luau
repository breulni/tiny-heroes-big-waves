-- Draws the monsters the server simulates. Moves them smoothly between snapshots and shows health bars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.config.Maps)
local Monsters = require(Shared.config.Monsters)
local PathMath = require(Shared.PathMath)
local MonsterModels = require(Shared.models.MonsterModels)

local MonsterView = {}

local LOST_AFTER = 1.5 -- seconds missing from the snapshots before a monster is removed
local SNAP_DISTANCE = 10
local SCALE = 1.3 -- normal monsters are drawn larger than built, so they read well on a phone

local folder: Folder
local origin = Vector3.zero
local paths = {}
local monsters = {}
local lastSnapshotAt = 0
local lastPositions = {} -- where recently removed monsters were, for effects that arrive in the same batch

local templates = {}
local function newModel(kind)
	if not templates[kind] then
		local model = MonsterModels.build(kind)
		local scale = if Monsters[kind].boss then 1 else SCALE
		model:ScaleTo(scale)
		local biggest, color = 0, Color3.new(1, 1, 1)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 and part.Size.Magnitude > biggest then
				biggest, color = part.Size.Magnitude, part.Color
			end
		end
		templates[kind] =
			{ model = model, color = color, height = (model:GetAttribute("Height") or 4) * scale }
	end
	local template = templates[kind]
	return template.model:Clone(), template.color, template.height
end

local function healthBar(model, height, boss)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Health"
	gui.Size = if boss then UDim2.fromScale(12, 1.3) else UDim2.fromScale(4.4, 0.7)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + 1.2, 0)
	gui.AlwaysOnTop = true
	gui.Enabled = boss ~= nil
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(38, 40, 66)
	back.BorderSizePixel = 0
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Position = UDim2.fromScale(0.03, 0.16)
	fill.Size = UDim2.fromScale(0.94, 0.68)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = if boss then Color3.fromRGB(255, 120, 60) else Color3.fromRGB(105, 220, 95)
	fill.Parent = back
	back.Parent = gui
	gui.Adornee = model.PrimaryPart
	gui.Parent = model
	return gui, fill
end

function MonsterView.reset(mapId: string?, arenaOrigin: Vector3?)
	for _, monster in monsters do
		monster.model:Destroy()
	end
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
	local gui, fill = healthBar(model, height, def.boss)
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
		look = nil,
		wingL = model:FindFirstChild("WingL"),
		wingR = model:FindFirstChild("WingR"),
	}
	monsters[event.id] = monster
	MonsterView._place(monster, 0)
	model.Parent = folder
end

function MonsterView.position(id: number): Vector3?
	local monster = monsters[id]
	if monster then
		return monster.model:GetPivot().Position
	end
	return lastPositions[id]
end

function MonsterView.remove(id: number)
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
	monster.model:Destroy()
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
				monster.hp = hp
				monster.fill.Size = UDim2.fromScale(0.94 * hp, 0.68)
				monster.gui.Enabled = true
			end
		end
	end
end

function MonsterView._place(monster, clock)
	local x, z, dx, dz = PathMath.at(monster.path, monster.dist)
	local direction = Vector3.new(dx, 0, dz)
	monster.look = if monster.look then monster.look:Lerp(direction, 0.18) else direction
	local held = bit32.band(monster.flags, 2) ~= 0
	local bob = if held then 0 else math.abs(math.sin(clock * monster.def.speed * 0.9 + monster.phase)) * 0.45
	local tilt = if held then 0 else math.sin(clock * monster.def.speed * 0.9 + monster.phase) * 0.07
	local y = bob + (if monster.def.flying then Maps.FLY_HEIGHT else 0)
	local look = if monster.look.Magnitude > 0.05 then monster.look else direction
	monster.model:PivotTo(CFrame.lookAlong(origin + Vector3.new(x, y, z), look) * CFrame.Angles(0, 0, tilt))
	if monster.wingL and monster.wingR then
		local flap = math.sin(clock * 14 + monster.phase) * 0.6
		local pivot = monster.model:GetPivot()
		monster.restL = monster.restL or pivot:ToObjectSpace(monster.wingL:GetPivot())
		monster.restR = monster.restR or pivot:ToObjectSpace(monster.wingR:GetPivot())
		monster.wingL:PivotTo(pivot * monster.restL * CFrame.Angles(0, 0, flap))
		monster.wingR:PivotTo(pivot * monster.restR * CFrame.Angles(0, 0, -flap))
	end
end

function MonsterView.step(dt: number, speed: number)
	local clock = os.clock()
	for id, monster in monsters do
		-- Snapshots do arrive but this one is no longer in them. A frozen app or lost packets don't count.
		if lastSnapshotAt - monster.seen > LOST_AFTER then
			MonsterView.remove(id)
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
