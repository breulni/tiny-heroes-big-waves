-- The rule of a map on Hard and Nightmare, made visible:
--   roots      dark roots round a defender and a column of light that shows where to run
--   sandstorm  sand across the view and thicker air; defenders near a hero keep a clear ring
--   shift      a trail of light from the gate the monsters leave to the gate they are coming through
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local HeroView = require(script.Parent.HeroView)
local Signs = require(script.Parent.Signs)
local Sound = require(script.Parent.Sound)

local RuleView = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local Neon, Wood = Enum.Material.Neon, Enum.Material.Wood
local BARK, VIOLET = C(42, 26, 38), C(160, 80, 255)
local SAND, CLEAR = C(214, 170, 104), C(150, 230, 255)
local ROOTS = 6
local FADE = 1.2

local rooted = {} -- [towerId] = { parts, position }
local clearRings = {} -- [towerId] = ring
local lastTowers = nil
local shiftParts = {}
local shiftRun = 0

---------------------------------------------------------------------------
-- roots
---------------------------------------------------------------------------

local function dropRoots(id)
	local entry = rooted[id]
	if entry then
		rooted[id] = nil
		for _, part in entry.parts do
			Signs.drop(part)
		end
	end
	return entry
end

-- A defender is grabbed for at most `seconds`.
function RuleView.rooted(id: number, seconds: number)
	local position, view = HeroView.position(id)
	if not position or rooted[id] then
		return
	end
	local height = (view.height or 8) * 0.45
	local parts = {}
	local stems = {}
	for i = 1, ROOTS do
		local part = Signs.part("Wedge", BARK, Wood, 0)
		local turn = ANG(0, i / ROOTS * math.pi * 2, 0)
		stems[i] = {
			part = part,
			base = CF(position) * turn * CF(0, 0, -2.6),
			height = height * (if i % 2 == 0 then 1 else 0.7),
		}
		table.insert(parts, part)
	end
	local ring = Signs.ring(VIOLET, 24)
	Signs.lay(ring, position + V3(0, 0.55, 0), 4.5)
	local column = Signs.part("Cylinder", VIOLET, Neon, 0.65)
	column.Size = V3(30, 0.9, 0.9)
	column.CFrame = CF(position + V3(0, view.height + 15, 0)) * ANG(0, 0, math.pi / 2)
	table.insert(parts, ring)
	table.insert(parts, column)
	local entry = { parts = parts, position = position, at = os.clock() }
	rooted[id] = entry
	-- they grow out of the ground, leaning in over the defender
	Effects.animate(0.3, function(a)
		if rooted[id] ~= entry then
			return false
		end
		for _, stem in stems do
			local h = math.max(stem.height * a, 0.1)
			stem.part.Size = V3(0.8, h, 1.4)
			stem.part.CFrame = stem.base * ANG(-0.45 * a, 0, 0) * CF(0, h / 2, 0)
		end
		return true
	end)
	Bursts.at("dust", position, C(70, 46, 66), 1.4, 8)
	Bursts.at("ring", position + V3(0, 0.5, 0), VIOLET, 5)
	Sound.play("roots")
	-- in case the word that it is free never arrives
	Effects.after(seconds + 2, function()
		if rooted[id] == entry then
			dropRoots(id)
		end
	end)
end

-- The roots snap. byHero = a player cut them loose.
function RuleView.freed(id: number, byHero: boolean?)
	local entry = dropRoots(id)
	if not entry then
		return
	end
	local at = entry.position + V3(0, 2, 0)
	Bursts.at("shards", at, BARK, 1.8, 16)
	Bursts.at("shards", at, VIOLET, 1.2, 10)
	Bursts.at("ring", entry.position + V3(0, 0.5, 0), if byHero then CLEAR else VIOLET, 7)
	if byHero then
		Bursts.at("stars", at + V3(0, 2, 0), CLEAR, 1.6, 6)
	end
	Sound.play("roots_break")
end

---------------------------------------------------------------------------
-- sandstorm
---------------------------------------------------------------------------

local storm = nil -- { wind, connection } while it blows
local saved = nil -- what the air looked like before, to put back exactly
local airTurn = 0

local function atmosphere(): Atmosphere?
	return Lighting:FindFirstChildOfClass("Atmosphere")
end

-- Glides the air towards `goal`, or towards how it was when goal is nil.
local function air(goal)
	local sky = atmosphere()
	if not sky or not saved then
		return
	end
	airTurn += 1
	local turn = airTurn
	local from = { Density = sky.Density, Haze = sky.Haze, Color = sky.Color }
	local to = goal or saved
	Effects.animate(FADE, function(a)
		if turn ~= airTurn then
			return false
		end
		sky.Density = from.Density + (to.Density - from.Density) * a
		sky.Haze = from.Haze + (to.Haze - from.Haze) * a
		sky.Color = from.Color:Lerp(to.Color, a)
		if a >= 1 and not goal then
			sky.Density, sky.Haze, sky.Color = saved.Density, saved.Haze, saved.Color
			saved = nil
		end
		return true
	end)
end

local function emitter(parent, texture, rate, life, speed, size, transparency, squash)
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Color = ColorSequence.new(SAND)
	particles.Rate = rate
	particles.Lifetime = NumberRange.new(life * 0.8, life)
	particles.Speed = NumberRange.new(speed * 0.8, speed)
	particles.Size = NumberSequence.new(size)
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, transparency),
		NumberSequenceKeypoint.new(0.75, transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.LightEmission, particles.LightInfluence = 0, 0.2
	particles.EmissionDirection = Enum.NormalId.Right
	particles.LockedToPart = true
	particles.SpreadAngle = Vector2.new(6, 6)
	if squash then
		particles.Orientation = Enum.ParticleOrientation.VelocityParallel
		particles.Squash = NumberSequence.new(squash)
	end
	particles.Parent = parent
	return particles
end

local function startStorm()
	if storm then
		return
	end
	local sky = atmosphere()
	if sky then
		saved = saved or { Density = sky.Density, Haze = sky.Haze, Color = sky.Color }
		air({
			Density = math.min(saved.Density + 0.16, 0.55),
			Haze = saved.Haze + 1.5,
			Color = saved.Color:Lerp(SAND, 0.65),
		})
	end
	local wind = Instance.new("Part")
	wind.Name = "SandWind"
	wind.Transparency = 1
	wind.Anchored = true
	wind.CanCollide, wind.CanQuery, wind.CanTouch, wind.CastShadow = false, false, false, false
	wind.Size = V3(2, 34, 50)
	local slow = Effects.isSlow()
	local streaks = "rbxasset://textures/particles/explosion01_implosion_main.dds"
	emitter(wind, streaks, if slow then 35 else 80, 1.1, 70, 0.7, 0.3, -1.8)
	local puffs = "rbxasset://textures/particles/smoke_main.dds"
	emitter(wind, puffs, if slow then 3 else 7, 2.2, 32, 9, 0.86)
	wind.Parent = Effects.folder()
	local function follow()
		local camera = workspace.CurrentCamera
		wind.CFrame = camera.CFrame * CF(-34, 2, -36)
	end
	follow()
	storm = { wind = wind, connection = RunService.RenderStepped:Connect(follow) }
	Sound.play("storm")
end

local function stopStorm()
	if not storm then
		return
	end
	local old = storm
	storm = nil
	for _, item in old.wind:GetChildren() do
		(item :: ParticleEmitter).Enabled = false
	end
	task.delay(2.4, function()
		old.connection:Disconnect()
		old.wind:Destroy()
	end)
	air(nil)
	for id, ring in clearRings do
		Signs.drop(ring)
		clearRings[id] = nil
	end
end

function RuleView.storm(on: boolean)
	if on then
		startStorm()
	else
		stopStorm()
	end
end

-- The defenders that still see clearly, because a hero is near.
local function clearSight(towers)
	for id, tower in towers do
		local position = storm and tower.near and HeroView.position(id)
		if position and not clearRings[id] then
			local ring = Signs.ring(CLEAR, 10)
			Signs.lay(ring, position + V3(0, 0.6, 0), 4.2)
			clearRings[id] = ring
		elseif not position and clearRings[id] then
			Signs.drop(clearRings[id])
			clearRings[id] = nil
		end
	end
	for id, ring in clearRings do
		if not towers[id] then
			Signs.drop(ring)
			clearRings[id] = nil
		end
	end
end

---------------------------------------------------------------------------
-- shifting gates
---------------------------------------------------------------------------

local function dropShift()
	shiftRun += 1
	for _, part in shiftParts do
		Signs.drop(part)
	end
	table.clear(shiftParts)
end

-- A trail over the ground from one gate to the other, for as long as the warning lasts.
function RuleView.shift(from: Vector3, to: Vector3, seconds: number)
	dropShift()
	local way = (to - from) * V3(1, 0, 1)
	if way.Magnitude < 1 then
		return
	end
	local steps = 10
	local length = way.Magnitude / steps
	for i = 1, steps do
		local at = from + way * ((i - 0.5) / steps)
		local part = Signs.part("Block", VIOLET, Neon, 0.8)
		part.Size = V3(1.1, 0.1, length * 0.6)
		part.CFrame = CFrame.lookAlong(V3(at.X, 0.7, at.Z), way)
		shiftParts[i] = part
	end
	local ring = Signs.ring(VIOLET, 22)
	Signs.lay(ring, V3(to.X, 0.6, to.Z), 7)
	table.insert(shiftParts, ring)
	local mine = shiftRun
	-- a wave of light runs towards the new gate
	Effects.animate(seconds + 0.5, function(a)
		if mine ~= shiftRun then
			return false
		end
		local head = (a * (seconds + 0.5) * 1.3) % 1
		for i = 1, steps do
			local behind = (head - i / steps) % 1
			shiftParts[i].Transparency = 0.1 + 0.75 * math.min(behind * 2.5, 1)
		end
		if a >= 1 then
			dropShift()
			return false
		end
		return true
	end)
	Bursts.at("rune", V3(to.X, 0.6, to.Z), VIOLET, 6)
	Sound.play("gate_warn")
end

---------------------------------------------------------------------------

-- Catches up with the state: for someone who joins halfway, or when an event got lost.
function RuleView.sync(run)
	if run.towers == lastTowers then
		return
	end
	lastTowers = run.towers
	for id, tower in run.towers do
		local left = tower.rootedLeft or 0
		if left > 0.3 and not rooted[id] then
			RuleView.rooted(id, left)
		elseif left <= 0 and rooted[id] and os.clock() - rooted[id].at > 1 then
			RuleView.freed(id)
		end
	end
	for id in rooted do
		if not run.towers[id] then
			dropRoots(id)
		end
	end
	RuleView.storm((run.stormLeft or 0) > 0 and run.phase ~= "won" and run.phase ~= "lost")
	clearSight(run.towers)
end

-- Everything back as it was, at once.
function RuleView.reset()
	for id in rooted do
		dropRoots(id)
	end
	stopStorm()
	airTurn += 1
	local sky = atmosphere()
	if sky and saved then
		sky.Density, sky.Haze, sky.Color = saved.Density, saved.Haze, saved.Color
	end
	saved = nil
	dropShift()
	lastTowers = nil
end

return RuleView
