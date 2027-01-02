-- Target selection, damage and status effects. Works on the plain tables owned by RunSim.
local Balance = require(game:GetService("ReplicatedStorage").Shared.config.Balance)
local Relics = require(script.Parent.Relics)
local Abilities = require(script.Parent.Abilities)
local Bonds = require(script.Parent.Bonds)
local Bosses = require(script.Parent.Bosses)

local Combat = {}

local BOSS_CONTROL = 0.35 -- share of root, stun and pull that still works on bosses
local HOLD_IMMUNITY = 2 -- seconds without a new root or stun, so nobody can be locked forever
local PULL_IMMUNITY = 2.5
local PULL_LIMIT = 70 -- studs one monster can be dragged back in total, so it always arrives in the end
local SHORT_HOLD = 0.3 -- flinches from normal attacks; they have their own immunity so they never block real holds
local SHORT_HOLD_IMMUNITY = 1.2
-- Specials push through the normal immunity, but have a longer one of their own.
local STRONG_HOLD_IMMUNITY = 6
local STRONG_PULL_IMMUNITY = 9

function Combat.canHit(def, monster)
	return def.hitsAir or not monster.flying
end

-- Higher goes first; equal monsters go by how close they are to the crystal.
local preference = {
	strong = function(monster)
		return monster.hp + monster.shield
	end,
	fast = function(monster)
		return monster.def.speed
	end,
	near = function(monster, tower)
		return -((monster.x - tower.x) ^ 2 + (monster.z - tower.z) ^ 2)
	end,
}

-- How far this defender sees right now: relics, and the storm of a map rule.
function Combat.sight(sim, tower)
	return Relics.range(sim, tower.stats.range) * (tower.sight or 1)
end

-- Living monsters in range: marked ones first, whatever this defender prefers, then in the order it wants them.
-- Without a choice: closest to the crystal first.
function Combat.inRange(sim, tower, range)
	local prefer = preference[tower.targeting]
	local found = {}
	local rangeSquared = range * range
	for _, monster in sim.monsters do
		if monster.hp > 0 and Combat.canHit(tower.def, monster) then
			local dx, dz = monster.x - tower.x, monster.z - tower.z
			if dx * dx + dz * dz <= rangeSquared then
				table.insert(found, monster)
			end
		end
	end
	table.sort(found, function(a, b)
		local markedA, markedB = Bonds.isMarked(sim, a), Bonds.isMarked(sim, b)
		if markedA ~= markedB then
			return markedA
		end
		if prefer then
			local pa, pb = prefer(a, tower), prefer(b, tower)
			if pa ~= pb then
				return pa > pb
			end
		end
		local ra, rb = a.path.length - a.dist, b.path.length - b.dist
		if ra ~= rb then
			return ra < rb
		end
		return a.id < b.id
	end)
	return found
end

local function near(sim, tower, x, z, radius, skip)
	local found = {}
	for _, monster in sim.monsters do
		if monster.hp > 0 and not (skip and skip[monster.id]) and Combat.canHit(tower.def, monster) then
			local dx, dz = monster.x - x, monster.z - z
			if dx * dx + dz * dz <= radius * radius then
				table.insert(found, { monster = monster, distance = dx * dx + dz * dz })
			end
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

-- Returns what the monster itself lost.
function Combat.damage(sim, tower, monster, amount, stats)
	if monster.hp <= 0 then
		return 0
	end
	if monster.armor > 0 then
		amount *= 1 - monster.armor * (1 - (stats.pierce or 0))
		amount *= stats.armorBonus or 1
	end
	amount = Relics.damage(sim, tower, monster, amount)
	local bond = Bonds.factor(sim, tower, monster)
	amount *= bond * Bosses.weakness(sim, monster)
	amount = Bosses.absorb(sim, tower, monster, amount)
	amount = Abilities.absorbBrace(sim, tower, monster, amount)
	amount = Abilities.absorb(sim, monster, amount)
	local dealt = math.min(Bosses.limit(monster, amount), monster.hp)
	monster.hp -= dealt
	tower.damage += dealt
	local owner = sim.players[tower.owner]
	if owner then
		owner.damage += dealt
	end
	Bonds.credit(sim, tower, monster, dealt, bond)
	if Relics.executes(sim, monster) then
		sim:_event({ t = "execute", id = monster.id })
		monster.hp = 0
	end
	Bosses.wounded(sim, monster)
	if monster.hp <= 0 then
		sim:_kill(monster, tower)
	end
	return dealt
end

function Combat.hold(sim, monster, seconds, strong)
	local now = sim.time
	if monster.boss then
		seconds *= BOSS_CONTROL
	end
	if not strong and seconds < SHORT_HOLD then
		if now < monster.shortHoldImmuneUntil then
			return
		end
		monster.heldUntil = math.max(monster.heldUntil, now + seconds)
		monster.shortHoldImmuneUntil = now + SHORT_HOLD_IMMUNITY
		return
	end
	if now < (if strong then monster.strongHoldImmuneUntil else monster.holdImmuneUntil) then
		return
	end
	monster.heldUntil = math.max(monster.heldUntil, now + seconds)
	if strong then
		monster.strongHoldImmuneUntil = monster.heldUntil + STRONG_HOLD_IMMUNITY
	end
	monster.holdImmuneUntil = monster.heldUntil + HOLD_IMMUNITY
end

function Combat.pull(sim, monster, studs, strong)
	if sim.time < (if strong then monster.strongPullImmuneUntil else monster.pullImmuneUntil) then
		return
	end
	if strong then
		monster.strongPullImmuneUntil = sim.time + STRONG_PULL_IMMUNITY
	end
	if monster.boss then
		studs *= BOSS_CONTROL
	end
	studs = math.min(studs, PULL_LIMIT - monster.pulled, monster.dist)
	monster.pulled += studs
	monster.dist -= studs
	monster.pullImmuneUntil = sim.time + PULL_IMMUNITY
	sim:_locate(monster)
end

function Combat.slow(sim, monster, share, seconds)
	if monster.boss then
		share *= 0.6
	end
	if sim.time >= monster.slowUntil or share >= monster.slow then
		monster.slow = share
		monster.slowUntil = sim.time + seconds
	end
end

function Combat.burn(sim, tower, monster, dps, seconds)
	if sim.time >= monster.burnUntil or dps >= monster.burn then
		monster.burn = dps
		monster.burnUntil = sim.time + seconds
		monster.burnTower = tower
	end
end

local function hit(sim, tower, monster, stats, factor)
	-- Status first, so a monster that dies from the hit does not need special handling.
	if stats.pull then
		Combat.pull(sim, monster, stats.pull)
	end
	if stats.slow then
		Combat.slow(sim, monster, stats.slow, stats.slowTime)
	end
	if stats.root then
		Combat.hold(sim, monster, stats.root)
	end
	if stats.stun then
		Combat.hold(sim, monster, stats.stun)
	end
	if stats.strongHold then
		Combat.hold(sim, monster, stats.strongHold, true)
	end
	if stats.burn then
		Combat.burn(sim, tower, monster, stats.burn, stats.burnTime)
	end
	Combat.damage(sim, tower, monster, stats.damage * factor, stats)
end

local shapes = {}

function shapes.single(_, _, stats, candidates)
	local targets = {}
	for i = 1, math.min(stats.targets, #candidates) do
		targets[i] = { candidates[i], 1 }
	end
	return targets
end
shapes.pulse = shapes.single

function shapes.splash(sim, tower, stats, candidates)
	local targets = {}
	local primary = candidates[1]
	for i, entry in near(sim, tower, primary.x, primary.z, stats.splash) do
		targets[i] = { entry.monster, 1 }
	end
	return targets
end

function shapes.chain(sim, tower, stats, candidates)
	local current, factor = candidates[1], 1
	local seen, targets = { [current.id] = true }, { { current, 1 } }
	while #targets < stats.targets do
		local nextUp = near(sim, tower, current.x, current.z, stats.chainRange, seen)[1]
		if not nextUp then
			break
		end
		current = nextUp.monster
		seen[current.id] = true
		factor *= stats.falloff
		table.insert(targets, { current, factor })
	end
	return targets
end

function shapes.cone(_, tower, stats, candidates)
	local primary = candidates[1]
	local px, pz = primary.x - tower.x, primary.z - tower.z
	local plen = math.max(math.sqrt(px * px + pz * pz), 0.01)
	local limit = math.cos(math.rad(stats.cone))
	local targets = {}
	for _, monster in candidates do
		local mx, mz = monster.x - tower.x, monster.z - tower.z
		local mlen = math.max(math.sqrt(mx * mx + mz * mz), 0.01)
		if (mx * px + mz * pz) / (mlen * plen) >= limit then
			table.insert(targets, { monster, 1 })
		end
	end
	return targets
end

local function ids(targets)
	local list = {}
	for i, target in targets do
		list[i] = target[1].id
	end
	return list
end

-- Normal attack. Returns the ids that were hit, or nil when nothing is in range.
function Combat.attack(sim, tower)
	local stats = tower.stats
	local candidates = Combat.inRange(sim, tower, Combat.sight(sim, tower))
	if #candidates == 0 then
		return nil
	end
	local targets = shapes[tower.def.shape](sim, tower, stats, candidates)
	local hitIds = ids(targets)
	for _, target in targets do
		hit(sim, tower, target[1], stats, target[2])
	end
	if Relics.strikesTwice(sim, tower) then
		for _, target in targets do
			Combat.damage(sim, tower, target[1], stats.damage * target[2], stats)
		end
	end
	return hitIds
end

-- Damage around a monster that just died.
function Combat.burst(sim, tower, source, radius, amount)
	for _, monster in table.clone(sim.monsters) do
		if
			monster ~= source
			and monster.hp > 0
			and (monster.x - source.x) ^ 2 + (monster.z - source.z) ^ 2 <= radius * radius
		then
			Combat.damage(sim, tower, monster, amount, { pierce = 1 })
		end
	end
end

-- Special attacks. Each gets the candidates in range and returns the ids it touched.
local specials = {}

local function forAll(sim, tower, candidates, extra, factor, limit)
	local stats = table.clone(tower.stats)
	for key, value in extra do
		stats[key] = value
	end
	local targets = {}
	for i = 1, math.min(limit or math.huge, #candidates) do
		targets[i] = { candidates[i], 1 }
	end
	local hitIds = ids(targets)
	for _, target in targets do
		hit(sim, tower, target[1], stats, factor)
	end
	return hitIds
end

function specials.GiantLoaf(sim, tower, candidates)
	local primary = candidates[1]
	local crowd = {}
	for i, entry in near(sim, tower, primary.x, primary.z, tower.stats.splash * 1.6) do
		crowd[i] = entry.monster
	end
	return forAll(sim, tower, crowd, { stun = 0.8 }, 5)
end

function specials.BigCatch(sim, tower, candidates)
	for _, monster in candidates do
		Combat.pull(sim, monster, 14, true)
	end
	return forAll(sim, tower, candidates, { slow = 0.5, slowTime = 3 }, 4)
end

function specials.QueensSwarm(sim, tower, candidates)
	local dps = tower.stats.damage / tower.stats.interval * 2.3
	return forAll(sim, tower, candidates, { burn = dps, burnTime = 5 }, 2.9)
end

function specials.AnvilDrop(sim, tower, candidates)
	return forAll(sim, tower, candidates, { strongHold = 2 }, 16, 2)
end

function specials.BrambleWall(sim, tower, candidates)
	return forAll(sim, tower, candidates, { strongHold = 3 }, 3)
end

function specials.Broadside(sim, tower, candidates)
	local all = {}
	for shot = 1, 5 do
		local alive = {}
		for _, monster in candidates do
			if monster.hp > 0 then
				table.insert(alive, monster)
			end
		end
		local primary = alive[(shot - 1) % 3 + 1] or alive[1]
		if alive[1] and Bonds.isMarked(sim, alive[1]) then
			primary = alive[1]
		end
		if not primary then
			break
		end
		table.insert(all, primary.id)
		for _, entry in near(sim, tower, primary.x, primary.z, tower.stats.splash) do
			hit(sim, tower, entry.monster, tower.stats, 0.8)
		end
	end
	return all
end

function specials.Thunderstorm(sim, tower, candidates)
	return forAll(sim, tower, candidates, { stun = 0.5 }, 3.5, 12)
end

function specials.Inferno(sim, tower, candidates)
	return forAll(sim, tower, candidates, { burn = tower.stats.burn * 2, burnTime = 4 }, 5)
end

-- power = share of the damage. alone = nobody pressed the button: then it waits for a crowd or a boss.
function Combat.special(sim, tower, power, alone)
	local candidates = Combat.inRange(sim, tower, Combat.sight(sim, tower) * 1.2)
	if #candidates == 0 then
		return nil
	end
	if alone and #candidates < Balance.AUTO_SPECIAL_CROWD and not candidates[1].boss then
		return nil
	end
	local full = tower.stats
	if power and power ~= 1 then
		tower.stats = table.clone(full)
		tower.stats.damage *= power
		tower.stats.burn = full.burn and full.burn * power
	end
	local targets = specials[tower.def.special.id](sim, tower, candidates)
	tower.stats = full
	return targets
end

return Combat
