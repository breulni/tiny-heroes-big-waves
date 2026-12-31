-- What monsters do besides walking. Each ability is a table in config/Monsters; RunSim calls the hooks.
--   shield  = share of health that a bubble absorbs first
--   revive  = share of health it rises with, once
--   split   = { monster, count } that burst out when it dies
--   summon  = { monster, count, every } that crawl out behind it
--   slam    = { every, radius, stun } heroes near it are stunned
--   enrage  = { at, speed } below this share of health it runs faster
local Abilities = {}

local SPREAD = 2.5 -- studs between children on the path
local SHORT_WARNING = 2 -- no slam or summon in the first seconds after the entrance

function Abilities.prepare(monster)
	local def = monster.def
	monster.shield = if def.shield then monster.maxHp * def.shield else 0
	monster.canRevive = def.revive ~= nil
	monster.slamIn = if def.slam then SHORT_WARNING + def.slam.every / 2 else nil
	monster.summonIn = if def.summon then SHORT_WARNING + def.summon.every / 2 else nil
end

local function children(sim, monster, spec)
	for i = 1, spec.count do
		sim:_spawn({
			monster = spec.monster,
			path = monster.pathIndex,
			dist = math.clamp(monster.dist - (i - (spec.count + 1) / 2) * SPREAD, 0, monster.path.length),
			parent = monster.id,
			-- Children pay little, so keeping a summoner alive is never a coin farm.
			worth = 0.25,
		})
	end
end

-- Takes the hit on the bubble first. Returns what is left for the monster itself.
function Abilities.absorb(sim, monster, amount)
	if monster.shield <= 0 then
		return amount
	end
	local absorbed = math.min(monster.shield, amount)
	monster.shield -= absorbed
	if monster.shield <= 0 then
		sim:_event({ t = "shieldBreak", id = monster.id })
	end
	return amount - absorbed
end

local WINDUP = 1.1 -- seconds between the warning circle and the blow, enough to walk out of it

-- True when the monster does not stay dead this time.
function Abilities.cheatsDeath(sim, monster)
	if not monster.canRevive then
		return false
	end
	monster.canRevive = false
	monster.hp = monster.maxHp * monster.def.revive
	monster.burnUntil = 0
	monster.heldUntil = math.max(monster.heldUntil, sim.time + 1)
	sim:_event({ t = "revive", id = monster.id })
	return true
end

function Abilities.died(sim, monster)
	if monster.def.split then
		sim:_event({ t = "split", id = monster.id })
		children(sim, monster, monster.def.split)
	end
end

local function slam(sim, monster, spec)
	local hit = {}
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and (tower.x - monster.x) ^ 2 + (tower.z - monster.z) ^ 2 <= spec.radius ^ 2 then
			tower.stunnedUntil = math.max(tower.stunnedUntil or 0, sim.time + spec.stun)
			table.insert(hit, id)
		end
	end
	sim:_slam(monster, spec.radius)
	sim:_event({ t = "slam", id = monster.id, towers = hit, duration = spec.stun })
end

function Abilities.step(sim, monster, dt)
	local def = monster.def
	if def.enrage and not monster.enraged and monster.hp < monster.maxHp * def.enrage.at then
		monster.enraged = true
		sim:_event({ t = "enrage", id = monster.id })
	end
	if sim.time < monster.heldUntil then
		return -- a held monster cannot act, so roots and stuns matter against bosses
	end
	if monster.slamIn then
		monster.slamIn -= dt
		if not monster.windingUp and monster.slamIn <= WINDUP then
			monster.windingUp = true
			sim:_event({ t = "windup", id = monster.id, radius = def.slam.radius, time = WINDUP })
		end
		if monster.slamIn <= 0 then
			monster.slamIn = def.slam.every
			monster.windingUp = false
			slam(sim, monster, def.slam)
		end
	end
	if monster.summonIn then
		monster.summonIn -= dt
		if monster.summonIn <= 0 then
			monster.summonIn = def.summon.every
			sim:_event({ t = "summon", id = monster.id })
			children(sim, monster, def.summon)
		end
	end
end

function Abilities.speed(monster)
	return if monster.enraged then monster.def.enrage.speed else 1
end

return Abilities
