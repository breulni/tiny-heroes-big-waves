-- Final bosses: three attacks that take turns, and a turning point where the boss hides behind a WARD that only a hero
-- breaks in time. Attacks are in config/Monsters, the ward in config/Balance.
-- Warnings and the ward count real seconds (sim.clock), because people walk at the same pace at every game speed.
-- Events always speak in game time, like everything else: the client divides by the game speed.
--   monster.phase  = 1, 2 (or 3 on Nightmare); nil for everything that is not a final boss
--   monster.ward   = health of the ward, 0 = none
--   monster.windup = the announced attack, lands at windup.at
local Balance = require(game:GetService("ReplicatedStorage").Shared.config.Balance)
local PathMath = require(game:GetService("ReplicatedStorage").Shared.PathMath)
local Strikes = require(script.Parent.Strikes)

local Bosses = {}

local WARD = Balance.WARD
local WARNING = 0.9 -- seconds every attack is on the ground before it lands, at least
local FIRST_ATTACK = 2 -- extra seconds after the entrance
local HURT = 45
local SPOT_REACH = 75 -- how far from the boss a spot looks for a defender
local MOST_SPOTS = 5

function Bosses.prepare(sim, monster)
	local def = monster.def
	if not def.attacks then
		return
	end
	monster.phase = 1
	monster.turns = if sim.difficultyId == "Nightmare" then WARD.turnsNightmare else WARD.turns
	monster.ward = 0
	monster.nextAttack = 1
	monster.attackIn = FIRST_ATTACK + def.attackEvery / 2
	monster.lastSpots = {}
end

-- Defenders, the one that did most first.
local function busiest(sim, x, z, reach, skip)
	local list = {}
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and (tower.x - x) ^ 2 + (tower.z - z) ^ 2 <= reach * reach then
			table.insert(list, tower)
		end
	end
	table.sort(list, function(a, b)
		local skipA, skipB = skip and skip[a.id] or false, skip and skip[b.id] or false
		if skipA ~= skipB then
			return skipB
		end
		return if a.damage ~= b.damage then a.damage > b.damage else a.id < b.id
	end)
	return list
end

-- Attacks: each returns what the event tells and the shape it will hit.
local attacks = {}

function attacks.slam(_, monster, spec)
	return { radius = spec.radius }, function()
		return Strikes.circle(monster.x, monster.z, spec.radius) -- it walks on, the circle with it
	end
end

function attacks.line(sim, monster, spec)
	local aim, nearest = nil, spec.length
	for _, fighter in sim:_heroes() do
		local distance = math.sqrt((fighter.x - monster.x) ^ 2 + (fighter.z - monster.z) ^ 2)
		if distance <= nearest then
			aim, nearest = fighter, distance
		end
	end
	aim = aim or busiest(sim, monster.x, monster.z, spec.length)[1]
	local _, _, dx, dz = PathMath.at(monster.path, monster.dist)
	if aim then
		local ax, az = aim.x - monster.x, aim.z - monster.z
		local length = math.sqrt(ax * ax + az * az)
		if length > 0.5 then
			dx, dz = ax / length, az / length
		end
	end
	local x, z = monster.x, monster.z
	local toX, toZ = x + dx * spec.length, z + dz * spec.length
	return { shape = "line", x = x, z = z, toX = toX, toZ = toZ, width = spec.width }, function()
		return Strikes.line(x, z, toX, toZ, spec.width)
	end
end

function attacks.spots(sim, monster, spec)
	local spots, hit = {}, {}
	for _, fighter in sim:_heroes() do
		table.insert(spots, { fighter.x, fighter.z })
	end
	local count = math.clamp(#spots + 1, spec.count, MOST_SPOTS)
	-- other defenders than the last time go first
	for _, tower in busiest(sim, monster.x, monster.z, SPOT_REACH, monster.lastSpots) do
		if #spots >= count then
			break
		end
		if not Strikes.spots(spots, spec.radius)(tower.x, tower.z) then
			table.insert(spots, { tower.x, tower.z })
			hit[tower.id] = true
		end
	end
	monster.lastSpots = hit
	return { shape = "spots", spots = spots, radius = spec.radius }, function()
		return Strikes.spots(spots, spec.radius)
	end
end

local function announce(sim, monster)
	local def = monster.def
	local spec = def.attacks[monster.nextAttack]
	local event, shape = attacks[spec.kind](sim, monster, spec)
	local wait = math.max(spec.time, WARNING)
	monster.nextAttack = monster.nextAttack % #def.attacks + 1
	monster.windup = { at = sim.clock + wait, spec = spec, shape = shape }
	event.t, event.id, event.time = "windup", monster.id, wait * sim.speed
	sim:_event(event)
end

local function land(sim, monster)
	local spec = monster.windup.spec
	local ids = Strikes.land(sim, monster.windup.shape(), spec.stun, spec.hurt or HURT)
	monster.windup = nil
	monster.attackIn = monster.def.attackEvery / WARD.faster ^ (monster.phase - 1)
	if spec.kind == "slam" then
		sim:_event({ t = "slam", id = monster.id, towers = ids, duration = spec.stun, radius = spec.radius })
	else
		sim:_event({ t = "strike", id = monster.id, shape = spec.kind, towers = ids, duration = spec.stun })
	end
end

-- The next turning point, as health. 0 when there is none left.
local function turn(monster)
	local share = monster.phase and monster.turns[monster.phase]
	return if share then monster.maxHp * share else 0
end

local function nextPhase(sim, monster)
	monster.ward = 0
	monster.phase += 1
	sim:_event({ t = "phase", id = monster.id, phase = monster.phase })
end

-- One big hit must not skip a turning point, so health never drops below it before the ward stood there.
function Bosses.limit(monster, amount)
	local floor = turn(monster)
	return if floor > 0 then math.clamp(monster.hp - floor, 0, amount) else amount
end

function Bosses.wounded(sim, monster)
	if monster.hp <= 0 or monster.ward ~= 0 or turn(monster) < monster.hp - monster.maxHp * 1e-6 then
		return
	end
	monster.ward = monster.maxHp * WARD.health
	monster.wardUntil = sim.clock + WARD.time
	sim:_event({ t = "ward", id = monster.id, time = WARD.time * sim.speed })
end

-- While it reels after a broken ward everything hits harder.
function Bosses.weakness(sim, monster)
	return if sim.time < (monster.reelUntil or 0) then 1 + WARD.weakness else 1
end

-- The ward takes the whole blow. Returns what is left for the boss.
function Bosses.absorb(sim, source, monster, amount)
	if (monster.ward or 0) <= 0 then
		return amount
	end
	monster.ward -= amount * (if source.heroId then WARD.defender else WARD.hero)
	if monster.ward <= 0 then
		monster.reelUntil = sim.time + WARD.reel
		monster.heldUntil = monster.reelUntil
		sim:_event({
			t = "wardBreak",
			id = monster.id,
			user = if source.heroId then nil else source.owner,
			time = WARD.reel,
		})
		nextPhase(sim, monster)
	end
	return 0
end

function Bosses.step(sim, monster, dt)
	if not monster.phase then
		return
	end
	-- What was announced lands, also when somebody holds the boss by now: the circle on the ground never lies.
	if monster.windup and sim.clock >= monster.windup.at - 1e-6 then
		land(sim, monster)
	end
	Bosses.wounded(sim, monster)
	if monster.ward > 0 then
		if sim.clock < monster.wardUntil then
			-- it stands still behind the ward
			monster.heldUntil = math.max(monster.heldUntil, sim.time + dt * 2)
			return
		end
		local ids = Strikes.stun(sim, Strikes.circle(monster.x, monster.z, WARD.radius), WARD.stun)
		sim:_event({ t = "wardFail", id = monster.id, towers = ids, duration = WARD.stun })
		nextPhase(sim, monster)
	end
	if sim.time < monster.heldUntil or monster.windup then
		return
	end
	monster.attackIn -= dt
	if monster.attackIn <= 0 then
		announce(sim, monster)
	end
end

return Bosses
