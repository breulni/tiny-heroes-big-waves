-- Heroes that are not tied to their spot: they run at monsters, stay on them, and walk home when it is quiet.
-- Home is where they were placed, or where a player last left them. Works on the plain tables owned by RunSim.
local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local Combat = require(script.Parent.Combat)

local Hunters = {}

local CLOSE_IN = 0.55 -- share of its range at which a hunter stops running and just fights
local ARRIVED = 0.2

local function reachable(tower, monster, leash)
	return monster.hp > 0
		and not monster.gone
		and (monster.x - tower.homeX) ^ 2 + (monster.z - tower.homeZ) ^ 2 <= leash * leash
end

-- Keeps its prey until that is dead or too far from home, so it never runs back and forth between two.
local function prey(sim, tower, hunt)
	local current = tower.prey
	if current and reachable(tower, current, hunt.leash) then
		return current
	end
	local from = { x = tower.homeX, z = tower.homeZ, def = tower.def, targeting = tower.targeting }
	tower.prey = Combat.inRange(sim, from, hunt.leash)[1]
	return tower.prey
end

local function walk(sim, tower, x, z, stopAt, most)
	local dx, dz = x - tower.x, z - tower.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance <= stopAt then
		return false
	end
	local share = math.min(most, distance - stopAt) / distance
	local halfX, halfZ = Maps.half(sim.mapId)
	tower.x = math.clamp(tower.x + dx * share, -halfX, halfX)
	tower.z = math.clamp(tower.z + dz * share, -halfZ, halfZ)
	return true
end

function Hunters.settle(tower)
	tower.homeX, tower.homeZ, tower.prey = tower.x, tower.z, nil
end

-- dt is game time: hunters keep up with the monsters at every speed.
function Hunters.step(sim, dt)
	for _, tower in sim.towers do
		local hunt = tower.def.hunt
		if not hunt or tower.driver then
			continue
		end
		tower.walking = false
		if sim.time < tower.stunnedUntil then
			continue
		end
		local target = prey(sim, tower, hunt)
		if target then
			tower.walking =
				walk(sim, tower, target.x, target.z, tower.stats.range * CLOSE_IN, hunt.speed * dt)
		else
			tower.walking = walk(sim, tower, tower.homeX, tower.homeZ, ARRIVED, hunt.speed * dt)
		end
	end
end

return Hunters
