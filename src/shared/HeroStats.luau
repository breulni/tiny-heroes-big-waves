-- Costs and effective numbers of a hero, including its trait. Used by the simulation and the UI.
local Heroes = require(script.Parent.config.Heroes)
local Traits = require(script.Parent.config.Traits)
local Balance = require(script.Parent.config.Balance)
local Terrain = require(script.Parent.Terrain)

local HeroStats = {}

local function round(n)
	return math.floor(n + 0.5)
end

function HeroStats.placeCost(heroId, traitId)
	local trait = traitId and Traits.defs[traitId]
	return round(Heroes.defs[heroId].cost * (trait and trait.cost or 1))
end

-- Cost to reach nextLevel (2, 3 or 4 = Champion)
function HeroStats.upgradeCost(heroId, traitId, nextLevel)
	local factor = if nextLevel == Heroes.CHAMPION
		then Balance.EVOLVE_COST
		else Balance.UPGRADE_COST[nextLevel]
	return factor and round(HeroStats.placeCost(heroId, traitId) * factor)
end

-- high = it stands on a hill
function HeroStats.form(heroId, level, traitId, high)
	local def = Heroes.defs[heroId]
	local stats = table.clone(def.forms[level])
	local trait = traitId and Traits.defs[traitId]
	if trait then
		stats.damage *= trait.damage or 1
		stats.interval *= trait.interval or 1
		stats.range *= trait.range or 1
	end
	if high and not def.melee then
		stats.range *= Terrain.RANGE
	end
	return stats
end

function HeroStats.specialCooldown(heroId, traitId)
	local trait = traitId and Traits.defs[traitId]
	return Heroes.defs[heroId].special.cooldown * (trait and trait.cooldown or 1)
end

return HeroStats
