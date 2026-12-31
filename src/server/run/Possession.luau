-- BECOME your heroes: a player takes over one placed hero and walks it around. The client only sends a direction;
-- position, hits and cooldowns are decided here. Works on the plain tables owned by RunSim.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Combat = require(script.Parent.Combat)
local Relics = require(script.Parent.Relics)
local Hunters = require(script.Parent.Hunters)

local Possession = {}

local STEER_TIMEOUT = 0.6 -- seconds without a new direction before the hero stops, for lost packets
local REACH = 1.1 -- a strike lands this share of its radius in front of the hero

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < 1e6
end

function Possession.driven(sim, userId)
	for _, tower in sim.towers do
		if tower.driver == userId then
			return tower
		end
	end
	return nil
end

function Possession.release(sim, userId)
	local tower = Possession.driven(sim, userId)
	if not tower then
		return false, "You are not a hero right now."
	end
	tower.driver = nil
	if tower.def.hunt then
		-- A hunter fights on from where you leave it, every other hero goes back to its spot.
		Hunters.settle(tower)
	else
		tower.x, tower.z = tower.homeX, tower.homeZ
	end
	Relics.refresh(sim)
	sim.dirty = true
	sim:_event({ t = "release", tower = tower.id, user = userId })
	return true
end

function Possession.start(sim, userId, towerId)
	local tower, message = sim:_controlled(userId, towerId)
	if not tower then
		return false, message
	end
	if tower.driver then
		return false, "Someone already is this hero."
	end
	Possession.release(sim, userId)
	tower.driver = userId
	tower.steerX, tower.steerZ, tower.steerAge = 0, 0, 0
	tower.faceX, tower.faceZ = 0, 1
	sim.dirty = true
	sim:_event({ t = "possess", tower = tower.id, user = userId })
	return true
end

function Possession.steer(sim, userId, x, z)
	local tower = Possession.driven(sim, userId)
	if not tower or not finite(x) or not finite(z) then
		return
	end
	local length = math.sqrt(x * x + z * z)
	if length > 1 then
		x, z = x / length, z / length
	end
	tower.steerX, tower.steerZ, tower.steerAge = x, z, 0
	if length > 0.1 then
		tower.faceX, tower.faceZ = x / math.min(length, 1), z / math.min(length, 1)
	end
end

-- The big blow. Hits everything around the spot in front of the hero, also when nothing is there.
function Possession.strike(sim, userId)
	local tower = Possession.driven(sim, userId)
	if not tower then
		return false, "Become a hero first."
	end
	if sim:isOver() then
		return false, "The run is over."
	end
	if sim.time < tower.stunnedUntil then
		return false, "This hero is stunned."
	end
	if (sim.strikes[userId] or 0) > 0 then
		return false, "Not ready yet."
	end
	sim.strikes[userId] = Balance.STRIKE_COOLDOWN
	local radius = Balance.STRIKE_RADIUS
	local x, z = tower.x + tower.faceX * radius * REACH / 2, tower.z + tower.faceZ * radius * REACH / 2
	-- Worth a fixed number of seconds of this hero's normal attacks, so every hero is fun to be.
	local power = tower.stats.damage / tower.stats.interval * Balance.STRIKE_POWER
	local targets = {}
	for _, monster in table.clone(sim.monsters) do
		if monster.hp > 0 and (monster.x - x) ^ 2 + (monster.z - z) ^ 2 <= radius * radius then
			table.insert(targets, monster.id)
			Combat.pull(sim, monster, Balance.STRIKE_PUSH)
			Combat.damage(sim, tower, monster, power, tower.stats)
		end
	end
	sim:_event({ t = "strike", tower = tower.id, x = x, z = z, radius = radius, targets = targets })
	return true
end

-- dt is real time: the hero walks at the same pace whatever the game speed is.
function Possession.step(sim, dt)
	local halfX, halfZ = Maps.half(sim.mapId)
	for userId, left in sim.strikes do
		sim.strikes[userId] = math.max(0, left - dt)
	end
	for _, tower in sim.towers do
		if tower.driver then
			tower.steerAge += dt
			if tower.steerAge > STEER_TIMEOUT then
				tower.steerX, tower.steerZ = 0, 0
			end
			if sim.time >= tower.stunnedUntil and (tower.steerX ~= 0 or tower.steerZ ~= 0) then
				tower.x += tower.steerX * Balance.DRIVE_SPEED * dt
				tower.z += tower.steerZ * Balance.DRIVE_SPEED * dt
				tower.x = math.clamp(tower.x, -halfX, halfX)
				tower.z = math.clamp(tower.z, -halfZ, halfZ)
			end
		end
	end
end

return Possession
