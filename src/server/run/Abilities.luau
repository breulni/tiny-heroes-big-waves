-- What monsters do besides walking. Each ability is a table in config/Monsters; RunSim calls the hooks.
--   shield  = share of health that a bubble absorbs first
--   revive  = share of health it rises with, once
--   split   = { monster, count } that burst out when it dies
--   summon  = { monster, count, every } that crawl out behind it
--   slam    = { every, radius, stun } heroes near it are hurt, defenders stunned; final bosses: see Bosses
--   enrage  = { at, speed } below this share of health it runs faster
local Strikes = require(script.Parent.Strikes)

local Abilities = {}

local SPREAD = 2.5 -- studs between children on the path
local SHORT_WARNING = 2 -- no slam or summon in the first seconds after the entrance

function Abilities.prepare(monster)
	local def = monster.def
	monster.shield = if def.shield then monster.maxHp * def.shield else 0
	monster.canRevive = def.revive ~= nil
	monster.slamIn = if def.slam and not def.attacks then SHORT_WARNING + def.slam.every / 2 else nil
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

local WINDUP = 1.1 -- real seconds between the warning circle and the blow, enough to walk out of it
local HURT = 45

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
	local hit = Strikes.land(sim, Strikes.circle(monster.x, monster.z, spec.radius), spec.stun, HURT)
	sim:_event({ t = "slam", id = monster.id, towers = hit, duration = spec.stun, radius = spec.radius })
end

function Abilities.step(sim, monster, dt)
	local def = monster.def
	if def.enrage and not monster.enraged and monster.hp < monster.maxHp * def.enrage.at then
		monster.enraged = true
		sim:_event({ t = "enrage", id = monster.id })
	end
	-- What was announced lands, held or not: the circle on the ground never lies.
	if monster.slamAt and sim.clock >= monster.slamAt - 1e-6 then
		monster.slamAt, monster.slamIn = nil, def.slam.every
		slam(sim, monster, def.slam)
	end
	if sim.time < monster.heldUntil then
		return -- a held monster cannot act, so roots and stuns matter against bosses
	end
	if monster.slamIn and not monster.slamAt then
		monster.slamIn -= dt
		if monster.slamIn <= WINDUP then
			monster.slamAt = sim.clock + WINDUP
			sim:_event({
				t = "windup",
				id = monster.id,
				radius = def.slam.radius,
				time = WINDUP * sim.speed,
			})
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
