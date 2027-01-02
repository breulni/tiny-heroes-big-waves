-- How a hero makes the defenders stronger: SUNDER, IGNITE, MARK and the light of the Paladin.
-- Numbers live in config/Classes under `bond`. Everything extra that defenders deal because of it is counted for the
-- player who made it possible, in players[].bond.
--   monster.sunderUntil, sunderBy, sunder = broken open until then, by whom, extra share of damage
--   monster.markUntil, markBy, mark       = the same for a mark
local Bonds = {}

local BURN = { pierce = 0.5 } -- the poison keeps going through half the armor when it explodes

local function isDefender(source)
	return source.heroId ~= nil
end

function Bonds.isMarked(sim, monster)
	return sim.time < (monster.markUntil or 0)
end

-- What a defender deals to this monster compared to without any hero.
function Bonds.factor(sim, tower, monster)
	if not isDefender(tower) then
		return 1
	end
	local factor = tower.blessed or 1
	if sim.time < (monster.sunderUntil or 0) then
		factor *= 1 + monster.sunder
	end
	if Bonds.isMarked(sim, monster) then
		factor *= 1 + monster.mark
	end
	return factor
end

local function add(sim, userId, amount)
	local player = sim.players[userId]
	if player then
		player.bond += amount
	end
end

-- Splits the extra part of a hit over the heroes who caused it, by how much each of them added.
function Bonds.credit(sim, tower, monster, dealt, factor)
	if factor <= 1 or dealt <= 0 then
		return
	end
	local blessed = (tower.blessed or 1) - 1
	local sunder = if sim.time < (monster.sunderUntil or 0) then monster.sunder else 0
	local mark = if Bonds.isMarked(sim, monster) then monster.mark else 0
	local unit = dealt * (1 - 1 / factor) / (blessed + sunder + mark)
	if blessed > 0 then
		add(sim, tower.blessedBy, unit * blessed)
	end
	if sunder > 0 then
		add(sim, monster.sunderBy, unit * sunder)
	end
	if mark > 0 then
		add(sim, monster.markBy, unit * mark)
	end
end

-- seconds run in real time, like everything a hero does. Two Warriors never add up, the last one gets the credit.
function Bonds.sunder(sim, fighter, monsters, seconds)
	local bond, ids = fighter.class.bond, {}
	for _, monster in monsters do
		if monster.hp > 0 then
			monster.sunder = bond.bonus
			monster.sunderBy = fighter.owner
			monster.sunderUntil = math.max(monster.sunderUntil or 0, sim.time + seconds * sim.speed)
			table.insert(ids, monster.id)
		end
	end
	if #ids > 0 then
		sim:_event({ t = "sunder", user = fighter.owner, targets = ids, time = seconds * sim.speed })
	end
end

-- One mark per Ranger: a new one takes the old one away.
function Bonds.mark(sim, fighter, monster)
	local bond, old = fighter.class.bond, fighter.marked
	if old and old ~= monster and old.markBy == fighter.owner then
		old.markUntil = 0
	end
	fighter.marked = monster
	monster.mark = bond.bonus
	monster.markBy = fighter.owner
	monster.markUntil = sim.time + bond.time * sim.speed
	sim:_event({ t = "mark", user = fighter.owner, id = monster.id, time = bond.time * sim.speed })
end

-- Poison or flames of a defender that are still in this monster, as damage.
local function rest(sim, monster)
	if sim.time >= monster.burnUntil or not isDefender(monster.burnTower) then
		return 0
	end
	return monster.burn * (monster.burnUntil - sim.time)
end

local function explode(sim, fighter, source, left)
	local bond, ids = fighter.class.bond, {}
	local tower, amount = source.burnTower, left * bond.factor
	source.burnUntil, source.burn = 0, 0 -- before the damage, so nothing can light it twice
	local extra = 0
	for _, monster in table.clone(sim.monsters) do
		if
			monster.hp > 0
			and (monster.x - source.x) ^ 2 + (monster.z - source.z) ^ 2 <= bond.radius * bond.radius
		then
			table.insert(ids, monster.id)
			local factor = Bonds.factor(sim, tower, monster) -- that part goes to whoever sundered or marked it
			local dealt = sim:_damage(tower, monster, amount, BURN) / factor
			-- what the poison would have done anyway is no merit of the Mage
			extra += if monster == source then math.max(0, dealt - left) else dealt
		end
	end
	add(sim, fighter.owner, extra)
	sim:_event({
		t = "ignite",
		user = fighter.owner,
		id = source.id,
		x = source.x,
		z = source.z,
		radius = bond.radius,
		targets = ids,
		damage = math.floor(amount),
	})
end

-- The fire of a Mage hit these monsters: the fullest ones explode, at most `most`. An explosion never lights
-- another one, only fire of a hero does.
function Bonds.ignite(sim, fighter, monsters, most)
	local full = {}
	for _, monster in monsters do
		local left = rest(sim, monster)
		if left > 0 then
			table.insert(full, { monster = monster, left = left })
		end
	end
	table.sort(full, function(a, b)
		return if a.left ~= b.left then a.left > b.left else a.monster.id < b.monster.id
	end)
	for i = 1, math.min(most, #full) do
		local left = rest(sim, full[i].monster) -- asked again: it may have risen from the first explosion
		if left > 0 then
			explode(sim, fighter, full[i].monster, left)
		end
	end
end

return Bonds
