-- The heroes that players are themselves. The avatar walks on the player's own device, so the server only takes over
-- where it is, never faster than the hero can run. Hits, damage, health and cooldowns are decided here.
-- Works on the plain tables owned by RunSim.
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Maps = require(Shared.config.Maps)
local Terrain = require(Shared.Terrain)
local Waves = require(script.Parent.Waves)
local Combat = require(script.Parent.Combat)

local Fighters = {}

local HASTE = 1.25 -- the avatar may be this much faster than it should before it runs away from its own hero
local BUFFER = 0.6 -- seconds of running that may arrive in one go, for a stuttering connection
local EARLY = 0.15 -- a blow may come this much too soon; it is added to the wait for the next one
local TOUCH, TOUCH_BOSS = 6.5, 11 -- how close a monster has to be to hurt
local HURT, HURT_BOSS, HURT_MOST = 9, 34, 60 -- per second
local SLAM = 45
local AIM = 0.25 -- monsters this much in front of a ranger go first (cosine)

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < 1e6
end

function Fighters.join(sim, userId, classId)
	local id = if Classes.get(classId) then classId else Classes.FIRST
	local def, old = Classes.defs[id], sim.fighters[userId]
	local same = old ~= nil and old.classId == id
	local x, z = sim.spawn[1], sim.spawn[2]
	sim.fighters[userId] = {
		owner = userId,
		classId = id,
		-- what Combat and Relics want to know about whoever deals the damage
		def = { hitsAir = true },
		stats = {},
		damage = 0,
		class = def,
		x = x,
		z = z,
		toX = x,
		toZ = z,
		lookX = 0,
		lookZ = -1,
		slack = 0,
		hp = if same then old.hp else def.health,
		maxHp = def.health,
		hurtAt = -100,
		downLeft = if old then old.downLeft else 0,
		attackAt = 0,
		autoAt = 0,
		autoBlow = 0,
		-- leaving and coming back does not refill the skill, heal or wake you up
		skillAt = old and old.skillAt or 0,
		blow = 0,
		blowAt = -100,
		streak = 0, -- hits in a row
		streakAt = -100,
		force = 1, -- what a streak makes of a blow
		storm = nil,
	}
end

function Fighters.leave(sim, userId)
	local fighter = sim.fighters[userId]
	if fighter then
		fighter.gone = true
	end
end

function Fighters.get(sim, userId)
	local fighter = sim.fighters[userId]
	return if fighter and not fighter.gone then fighter else nil
end

-- Where the avatar is, relative to the arena, and which way it looks.
function Fighters.report(sim, userId, x, z, lookX, lookZ)
	local fighter = Fighters.get(sim, userId)
	if not fighter or not finite(x) or not finite(z) then
		return
	end
	local halfX, halfZ = Maps.half(sim.mapId)
	fighter.toX, fighter.toZ = math.clamp(x, -halfX, halfX), math.clamp(z, -halfZ, halfZ)
	if finite(lookX) and finite(lookZ) then
		local length = math.sqrt(lookX * lookX + lookZ * lookZ)
		if length > 0.01 then
			fighter.lookX, fighter.lookZ = lookX / length, lookZ / length
		end
	end
end

-- Health of an ordinary monster in this wave: what one unit of power is worth.
local function worth(sim)
	return Waves.baseHp(sim.mapId, sim.difficultyId, sim.wave, 1) * sim.speed
end

local function within(sim, x, z, radius)
	local found = {}
	for _, monster in sim.monsters do
		local distance = (monster.x - x) ^ 2 + (monster.z - z) ^ 2
		if monster.hp > 0 and distance <= radius * radius then
			table.insert(found, { monster = monster, distance = distance })
		end
	end
	table.sort(found, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.monster.id < b.monster.id
	end)
	return found
end

-- Archers see further from a hill.
local function reachOf(sim, fighter, spec)
	local high = fighter.class.ranged and Terrain.onTop(sim.mapId, fighter.x, fighter.z)
	return spec.reach * (if high then Terrain.RANGE else 1)
end

local function hit(sim, fighter, monster, power, air)
	Combat.damage(
		sim,
		fighter,
		monster,
		power * fighter.force * worth(sim) * (if monster.flying then air or 1 else 1),
		fighter.stats
	)
end

local function ready(sim, userId)
	local fighter = Fighters.get(sim, userId)
	if not fighter then
		return nil, "You are not in this run."
	elseif sim:isOver() then
		return nil, "The run is over."
	elseif fighter.downLeft > 0 then
		return nil, "You are knocked out."
	end
	return fighter
end

local blows = {}

function blows.Warrior(sim, fighter, spec, heavy)
	local near = within(sim, fighter.x, fighter.z, spec.reach)[1]
	local dx, dz = fighter.lookX, fighter.lookZ
	if near and near.distance > 1 then
		local length = math.sqrt(near.distance)
		dx, dz = (near.monster.x - fighter.x) / length, (near.monster.z - fighter.z) / length
	end
	local x, z = fighter.x + dx * spec.radius * 0.6, fighter.z + dz * spec.radius * 0.6
	local targets = {}
	for i, item in within(sim, x, z, spec.radius) do
		if i > spec.most then
			break
		end
		table.insert(targets, item.monster.id)
		Combat.pull(sim, item.monster, spec.push * (if heavy then 2 else 1))
		hit(sim, fighter, item.monster, spec.power * (if heavy then spec.heavy else 1), spec.air)
	end
	return x, z, targets
end

function blows.Ranger(sim, fighter, spec, heavy)
	local reach = reachOf(sim, fighter, spec)
	local list = within(sim, fighter.x, fighter.z, reach)
	local aim = list[1]
	for _, item in list do
		local length = math.max(math.sqrt(item.distance), 0.1)
		local ahead = (item.monster.x - fighter.x) * fighter.lookX
			+ (item.monster.z - fighter.z) * fighter.lookZ
		if ahead / length > AIM then
			aim = item
			break
		end
	end
	local dx, dz = fighter.lookX, fighter.lookZ
	if aim and aim.distance > 1 then
		local length = math.sqrt(aim.distance)
		dx, dz = (aim.monster.x - fighter.x) / length, (aim.monster.z - fighter.z) / length
	end
	local targets, far = {}, reach
	for _, item in list do
		local mx, mz = item.monster.x - fighter.x, item.monster.z - fighter.z
		local along, beside = mx * dx + mz * dz, math.abs(mx * dz - mz * dx)
		if along >= -1 and beside <= spec.width and #targets <= spec.pierce then
			table.insert(targets, item.monster.id)
			far = math.max(along, 1)
			hit(sim, fighter, item.monster, spec.power * (if heavy then spec.heavy else 1), spec.air)
		end
	end
	return fighter.x + dx * far, fighter.z + dz * far, targets
end

local function blow(sim, fighter, step, auto)
	local spec, heavy = fighter.class.attack, step == Classes.COMBO
	local rank
	if not auto then
		if sim.clock - fighter.streakAt > Classes.STREAK_BREAK then
			fighter.streak = 0
		end
		rank = Classes.streak(fighter.streak)
	end
	local force = 1 + (if rank then rank.bonus else 0)
	fighter.force = force
	local x, z, targets = blows[fighter.classId](sim, fighter, spec, heavy)
	fighter.force = 1
	if not auto and #targets > 0 then
		fighter.streak += #targets
		fighter.streakAt = sim.clock
	end
	sim:_event({
		t = "blow",
		user = fighter.owner,
		step = step,
		auto = auto,
		x = x,
		z = z,
		targets = targets,
		streak = if auto then nil else fighter.streak,
		damage = math.floor(spec.power * force * (if heavy then spec.heavy else 1) * worth(sim)),
	})
end

function Fighters.attack(sim, userId)
	local fighter, message = ready(sim, userId)
	if not fighter then
		return false, message
	end
	local now, spec = sim.clock, fighter.class.attack
	if now < fighter.attackAt - EARLY then
		return false, "Not ready yet."
	end
	fighter.attackAt = math.max(now, fighter.attackAt) + spec.interval
	fighter.blow = if now - fighter.blowAt > Classes.COMBO_BREAK then 1 else fighter.blow % Classes.COMBO + 1
	fighter.blowAt = now
	fighter.autoAt = now + Classes.AUTO_AFTER
	blow(sim, fighter, fighter.blow)
	return true
end

-- Whoever builds, runs or has no thumb free still has a hero that fights.
local function fightAlone(sim, fighter)
	local now, spec = sim.clock, fighter.class.attack
	if now < fighter.autoAt or now < fighter.attackAt or sim:isOver() then
		return
	end
	if not within(sim, fighter.x, fighter.z, reachOf(sim, fighter, spec))[1] then
		return
	end
	-- attackAt stays free: a press of the button right after this must never be refused
	fighter.autoAt = now + spec.interval * Classes.AUTO_SLOWER
	fighter.autoBlow = fighter.autoBlow % (Classes.COMBO - 1) + 1
	blow(sim, fighter, fighter.autoBlow, true)
end

local skills = {}

function skills.Earthbreaker(sim, fighter, spec)
	local targets = {}
	for _, item in within(sim, fighter.x, fighter.z, spec.radius) do
		table.insert(targets, item.monster.id)
		Combat.pull(sim, item.monster, spec.push, true)
		Combat.hold(sim, item.monster, spec.hold * sim.speed, true)
		hit(sim, fighter, item.monster, spec.power)
	end
	return fighter.x, fighter.z, targets
end

-- Lands where most monsters are.
function skills.ArrowStorm(sim, fighter, spec)
	local best, most
	for _, item in within(sim, fighter.x, fighter.z, reachOf(sim, fighter, spec)) do
		local count = #within(sim, item.monster.x, item.monster.z, spec.radius)
		if not most or count > most then
			best, most = item.monster, count
		end
	end
	if not best then
		return nil
	end
	fighter.storm = { x = best.x, z = best.z, left = spec.pulses, wait = 0.3 }
	return best.x, best.z, {}
end

function Fighters.skill(sim, userId)
	local fighter, message = ready(sim, userId)
	if not fighter then
		return false, message
	end
	if sim.clock < fighter.skillAt then
		return false, "Not ready yet."
	end
	local spec = fighter.class.skill
	local x, z, targets = skills[spec.id](sim, fighter, spec)
	if not x then
		return false, "No monsters in range."
	end
	fighter.skillAt = sim.clock + spec.cooldown
	sim:_event({
		t = "skill",
		user = userId,
		id = spec.id,
		x = x,
		z = z,
		targets = targets,
		damage = math.floor(spec.power * worth(sim)),
	})
	return true, { wait = spec.cooldown }
end

local function rain(sim, fighter, dt)
	local storm, spec = fighter.storm, fighter.class.skill
	storm.wait -= dt
	if storm.wait > 0 then
		return
	end
	storm.wait += spec.every
	storm.left -= 1
	local targets = {}
	for _, item in within(sim, storm.x, storm.z, spec.radius) do
		table.insert(targets, item.monster.id)
		Combat.slow(sim, item.monster, spec.slow, 1)
		hit(sim, fighter, item.monster, spec.power, fighter.class.attack.air)
	end
	sim:_event({
		t = "rain",
		user = fighter.owner,
		x = storm.x,
		z = storm.z,
		targets = targets,
		damage = math.floor(spec.power * worth(sim)),
	})
	if storm.left <= 0 then
		fighter.storm = nil
	end
end

local function hurt(sim, fighter, amount)
	if fighter.downLeft > 0 or amount <= 0 then
		return
	end
	fighter.hp -= amount
	fighter.hurtAt = sim.clock
	if fighter.hp <= 0 then
		fighter.hp, fighter.downLeft, fighter.storm = 0, Classes.DOWN_TIME, nil
		fighter.streak = 0
		sim:_event({ t = "down", user = fighter.owner, x = fighter.x, z = fighter.z })
		fighter.x, fighter.z = sim.spawn[1], sim.spawn[2]
		fighter.toX, fighter.toZ = fighter.x, fighter.z
	end
end

-- A boss that slams the ground also hits whoever stands next to it.
function Fighters.slam(sim, x, z, radius)
	for _, fighter in sim.fighters do
		if not fighter.gone and (fighter.x - x) ^ 2 + (fighter.z - z) ^ 2 <= radius * radius then
			hurt(sim, fighter, SLAM)
		end
	end
end

local function walk(sim, fighter, dt)
	local speed = fighter.class.speed * HASTE * Terrain.speed(sim.mapId, fighter.x, fighter.z)
	fighter.slack = math.min(fighter.slack + speed * dt, speed * BUFFER)
	local dx, dz = fighter.toX - fighter.x, fighter.toZ - fighter.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > 0 then
		local step = math.min(distance, fighter.slack)
		fighter.slack -= step
		fighter.x += dx / distance * step
		fighter.z += dz / distance * step
	end
end

local function touched(sim, fighter, dt)
	local total = 0
	for _, monster in sim.monsters do
		if monster.hp > 0 and not monster.flying and sim.time >= monster.heldUntil then
			local reach = if monster.boss then TOUCH_BOSS else TOUCH
			if (monster.x - fighter.x) ^ 2 + (monster.z - fighter.z) ^ 2 <= reach * reach then
				total += if monster.boss then HURT_BOSS else HURT
			end
		end
	end
	hurt(sim, fighter, math.min(total, HURT_MOST) * dt)
end

-- dt is real time. sim.clock counts it, because a hero runs and swings at the same pace at every game speed.
function Fighters.step(sim, dt)
	sim.clock += dt
	for _, fighter in sim.fighters do
		if fighter.gone then
			continue
		end
		if fighter.downLeft > 0 then
			fighter.downLeft -= dt
			if fighter.downLeft <= 0 then
				fighter.downLeft, fighter.hp = 0, fighter.maxHp
				sim:_event({ t = "up", user = fighter.owner })
			end
			continue
		end
		walk(sim, fighter, dt)
		if fighter.storm then
			rain(sim, fighter, dt)
		end
		fightAlone(sim, fighter)
		touched(sim, fighter, dt)
		local ground = Terrain.at(sim.mapId, fighter.x, fighter.z)
		hurt(sim, fighter, (ground and Terrain.KINDS[ground].hurt or 0) * dt)
		if sim.clock - fighter.hurtAt > Classes.REGEN_AFTER then
			fighter.hp = math.min(fighter.maxHp, fighter.hp + fighter.maxHp * Classes.REGEN * dt)
		end
	end
end

return Fighters
