-- What the relics of a run do. RunSim and Combat call these hooks; numbers and texts live in config/Relics.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Config = require(Shared.config.Relics)

local Relics = {}

local defs = Config.defs

-- Three different relics the team does not have yet. rng() returns a number in [0, 1).
function Relics.offer(sim, rng)
	local pool = {}
	for _, id in Config.ORDER do
		if not sim.relics[id] then
			table.insert(pool, id)
		end
	end
	local options = {}
	while #options < Config.CHOICES and #pool > 0 do
		table.insert(options, table.remove(pool, math.floor(rng() * #pool) + 1))
	end
	return options
end

function Relics.isOfferedAfter(wave, endless)
	if table.find(Config.AFTER_WAVES, wave) then
		return true
	end
	-- Endless keeps offering until every relic is taken.
	return endless and wave > 15 and (wave - 15) % 4 == 0
end

-- Heroes standing close to this one. Hunters count where they live, or the bonus would flicker while they run.
local function neighbours(sim, tower, radius)
	local count = 0
	for _, other in sim.towers do
		if
			other ~= tower
			and (other.homeX - tower.homeX) ^ 2 + (other.homeZ - tower.homeZ) ^ 2 <= radius * radius
		then
			count += 1
		end
	end
	return count
end

-- Recalculates what depends on where heroes stand. Called when a hero is placed or sold or a relic is gained.
function Relics.refresh(sim)
	local has = sim.relics
	for _, tower in sim.towers do
		local bonus = 1
		if has.LoneWolf and neighbours(sim, tower, defs.LoneWolf.radius) == 0 then
			bonus += defs.LoneWolf.bonus
		end
		if has.IronPhalanx then
			local count = neighbours(sim, tower, defs.IronPhalanx.radius)
			bonus += defs.IronPhalanx.bonus * math.min(count, defs.IronPhalanx.max)
		end
		tower.might = bonus
	end
end

function Relics.range(sim, range)
	return if sim.relics.HawkEye then range * (1 + defs.HawkEye.range) else range
end

function Relics.damage(sim, tower, monster, amount)
	local has = sim.relics
	amount *= (tower.might or 1) * (if tower.driver then Balance.DRIVE_DAMAGE else 1)
	if has.FrostBrand and (sim.time < monster.slowUntil or sim.time < monster.heldUntil) then
		amount *= 1 + defs.FrostBrand.bonus
	end
	if has.GiantSlayer and monster.boss then
		amount *= 1 + defs.GiantSlayer.bonus
	end
	return amount
end

function Relics.executes(sim, monster)
	return sim.relics.Headsman ~= nil
		and not monster.boss
		and monster.hp > 0
		and monster.hp < monster.maxHp * defs.Headsman.below
end

-- True when this attack has to strike a second time.
function Relics.strikesTwice(sim, tower)
	if not sim.relics.TwinFangs then
		return false
	end
	tower.strikes = (tower.strikes or 0) + 1
	return tower.strikes % defs.TwinFangs.every == 0
end

function Relics.coinFactor(sim)
	return if sim.relics.GreedIdol then 1 + defs.GreedIdol.coins else 1
end

function Relics.hpFactor(sim)
	return if sim.relics.GreedIdol then 1 + defs.GreedIdol.hp else 1
end

function Relics.chargeFactor(sim)
	return if sim.relics.WarDrum then defs.WarDrum.factor else 1
end

function Relics.cooldownFactor(sim)
	return if sim.relics.Hourglass then defs.Hourglass.factor else 1
end

return Relics
