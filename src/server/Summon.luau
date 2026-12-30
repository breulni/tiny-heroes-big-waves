-- Summon rolls. Pure: the server passes its own random source, the client only asks to summon.
local Shared = game:GetService("ReplicatedStorage").Shared
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)

local Summon = {}

local byRarity = {}
for _, heroId in Heroes.ORDER do
	local rarity = Heroes.defs[heroId].rarity
	byRarity[rarity] = byRarity[rarity] or {}
	table.insert(byRarity[rarity], heroId)
end
local GUARANTEED = { epic = true, legendary = true }

local function pick(odds, allowed, rng)
	local total = 0
	for _, rarity in Rarities.ORDER do
		if not allowed or allowed[rarity] then
			total += odds[rarity]
		end
	end
	local roll = rng() * total
	local last
	for _, rarity in Rarities.ORDER do
		if not allowed or allowed[rarity] then
			last = rarity
			roll -= odds[rarity]
			if roll < 0 then
				return rarity
			end
		end
	end
	return last
end

-- rng() returns a number in [0, 1)
function Summon.roll(data, lucky, rng)
	if data.stars < Rarities.SUMMON_COST then
		return false, "Not enough stars."
	end
	if lucky and data.luckyTickets < 1 then
		return false, "You need a Lucky Ticket."
	end
	data.stars -= Rarities.SUMMON_COST
	if lucky then
		data.luckyTickets -= 1
	end

	local pity = data.pity >= Rarities.PITY
	local rarity =
		pick(if lucky then Rarities.LUCKY_ODDS else Rarities.ODDS, if pity then GUARANTEED else nil, rng)
	local pool = byRarity[rarity]
	local heroId = pool[math.min(math.floor(rng() * #pool) + 1, #pool)]
	data.summons += 1
	data.pity = if GUARANTEED[rarity] then 0 else data.pity + 1

	local result = { heroId = heroId, rarity = rarity, isNew = false, refund = 0, pity = pity }
	local owned = data.heroes[heroId]
	if not owned then
		data.heroes[heroId] = { copies = 0, champion = false }
		result.isNew = true
	elseif owned.champion or owned.copies >= Rarities.defs[rarity].copies then
		-- Nothing left to use the copy for, so it turns into stars.
		result.refund = Rarities.defs[rarity].refund
		data.stars += result.refund
	else
		owned.copies += 1
	end
	return true, result
end

return Summon
