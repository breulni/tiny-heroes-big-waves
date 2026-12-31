-- Summon rolls. Pure: the server passes its own random source, the client only asks to summon.
local Shared = game:GetService("ReplicatedStorage").Shared
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Balance = require(Shared.config.Balance)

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

-- The heroes a free summon can give: always a new one, from the lowest rarity that still has one.
function Summon.freePool(data)
	for _, rarity in Rarities.ORDER do
		local pool = {}
		for _, heroId in byRarity[rarity] or {} do
			if not data.heroes[heroId] then
				table.insert(pool, heroId)
			end
		end
		if #pool > 0 then
			return pool, rarity
		end
	end
	return {}, nil
end

local function give(data, heroId)
	data.heroes[heroId] = { copies = 0, champion = false }
	-- An empty spot in the team is filled right away, so the new hero is there in the next run.
	if #data.team < Balance.TEAM_SIZE and not table.find(data.team, heroId) then
		table.insert(data.team, heroId)
		return true
	end
	return false
end

function Summon.free(data, rng)
	if data.freeSummons < 1 then
		return false, "No free summon left."
	end
	local pool, rarity = Summon.freePool(data)
	data.freeSummons -= 1
	if not rarity then
		data.stars += Rarities.SUMMON_COST
		return false, "You own every defender, so you got the stars instead."
	end
	local heroId = pool[math.min(math.floor(rng() * #pool) + 1, #pool)]
	local joined = give(data, heroId)
	data.summons += 1
	return true,
		{
			heroId = heroId,
			rarity = rarity,
			isNew = true,
			refund = 0,
			pity = false,
			free = true,
			joined = joined,
		}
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
		result.joined = give(data, heroId)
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
