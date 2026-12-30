local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Summon = require(Server.Summon)
local PlayerData = require(Server.PlayerData)
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)

-- Park-Miller: exact in doubles, so every run of the suite rolls the same numbers.
local function seeded(seed)
	local state = seed
	return function()
		state = state * 48271 % 2147483647
		return (state - 1) / 2147483646
	end
end
local function always(value)
	return function()
		return value
	end
end
local function player(stars, tickets)
	local data = PlayerData.template()
	data.stars = stars or 1e9
	data.luckyTickets = tickets or 0
	return data
end
local GOOD = { epic = true, legendary = true }

-- Shares per rarity with the pity counter held at a fixed value.
local function shares(samples, lucky, pity, seed)
	local data, rng = player(1e9, 1e9), seeded(seed)
	local counts, heroes = { common = 0, rare = 0, epic = 0, legendary = 0 }, {}
	for _ = 1, samples do
		data.pity = pity
		local ok, result = Summon.roll(data, lucky, rng)
		assert(ok, "summon refused")
		assert(Heroes.defs[result.heroId].rarity == result.rarity, "hero does not match its rarity")
		counts[result.rarity] += 1
		heroes[result.heroId] = (heroes[result.heroId] or 0) + 1
	end
	for rarity, count in counts do
		counts[rarity] = count / samples
	end
	return counts, heroes
end

return function(t)
	local expect = t.expect

	t.test("a summon costs 50 stars and records it", function()
		local data = player(120)
		local ok, result = Summon.roll(data, false, seeded(1))
		expect.truthy(ok)
		expect.truthy(Heroes.defs[result.heroId])
		expect.equal(data.stars, 70 + result.refund)
		expect.equal(data.summons, 1)
		expect.equal(data.luckyTickets, 0)
	end)
	t.test("without enough stars nothing is spent or changed", function()
		for _, stars in { 0, 1, 49 } do
			local data = player(stars, 2)
			data.pity = 7
			local before = table.clone(data.heroes)
			for _, lucky in { false, true } do
				expect.falsy(Summon.roll(data, lucky, seeded(1)))
			end
			expect.equal(data.stars, stars)
			expect.equal(data.luckyTickets, 2)
			expect.equal(data.pity, 7)
			expect.equal(data.summons, 0)
			expect.deepEqual(data.heroes, before)
		end
	end)
	t.test("a lucky summon needs a ticket, refusal spends nothing", function()
		local data = player(100, 0)
		expect.falsy(Summon.roll(data, true, seeded(1)))
		expect.equal(data.stars, 100)
		expect.equal(data.luckyTickets, 0)
		expect.equal(data.summons, 0)
		data.luckyTickets = 1
		expect.truthy(Summon.roll(data, true, seeded(1)))
		expect.equal(data.luckyTickets, 0)
		expect.falsy(Summon.roll(data, true, seeded(1)))
	end)
	t.test("a normal summon leaves tickets alone", function()
		local data = player(100, 3)
		expect.truthy(Summon.roll(data, false, seeded(1)))
		expect.equal(data.luckyTickets, 3)
	end)
	t.test("stars never go negative however often someone summons", function()
		local data, rng = player(500, 4), seeded(9)
		for i = 1, 300 do
			Summon.roll(data, i % 2 == 0, rng)
			expect.truthy(data.stars >= 0 and data.luckyTickets >= 0)
		end
	end)
	t.test("odds boundaries sit exactly at 70, 92 and 99 percent", function()
		local cases = {
			{ 0, "common" },
			{ 0.699, "common" },
			{ 0.701, "rare" },
			{ 0.919, "rare" },
			{ 0.921, "epic" },
			{ 0.989, "epic" },
			{ 0.991, "legendary" },
			{ 0.999999999, "legendary" },
		}
		for _, case in cases do
			local ok, result = Summon.roll(player(), false, always(case[1]))
			expect.truthy(ok)
			expect.equal(result.rarity, case[2])
		end
	end)
	t.test("normal odds over 100k rolls match the shown numbers", function()
		local got = shares(100000, false, 0, 12345)
		for rarity, percent in Rarities.ODDS do
			local p = percent / 100
			expect.near(got[rarity], p, 4 * math.sqrt(p * (1 - p) / 100000))
		end
	end)
	t.test("lucky odds over 100k rolls match the shown numbers", function()
		local got = shares(100000, true, 0, 54321)
		for rarity, percent in Rarities.LUCKY_ODDS do
			local p = percent / 100
			expect.near(got[rarity], p, 4 * math.sqrt(p * (1 - p) / 100000))
		end
	end)
	t.test("every hero of a rarity is equally likely", function()
		local rates, heroes = shares(40000, false, 0, 777)
		local size = {}
		for _, id in Heroes.ORDER do
			local rarity = Heroes.defs[id].rarity
			size[rarity] = (size[rarity] or 0) + 1
		end
		for _, id in Heroes.ORDER do
			local rarity = Heroes.defs[id].rarity
			local expected = 40000 * rates[rarity] / size[rarity]
			expect.near(heroes[id] or 0, expected, 5 * math.sqrt(expected))
		end
	end)
	t.test("after 30 summons without epic the next one is guaranteed, then it resets", function()
		for _, lucky in { false, true } do
			local data = player(1e9, 1e9)
			for i = 1, 30 do
				local _, result = Summon.roll(data, lucky, always(0))
				expect.equal(result.rarity, "common")
				expect.equal(result.pity, false)
				expect.equal(data.pity, i)
			end
			local _, forced = Summon.roll(data, lucky, always(0))
			expect.equal(forced.rarity, "epic")
			expect.equal(forced.pity, true)
			expect.equal(data.pity, 0)
			local _, after = Summon.roll(data, lucky, always(0))
			expect.equal(after.rarity, "common")
			expect.equal(after.pity, false)
			expect.equal(data.pity, 1)
		end
	end)
	t.test("a natural epic or legendary resets the pity counter", function()
		for _, roll in { 0.95, 0.995 } do
			local data = player()
			data.pity = 12
			Summon.roll(data, false, always(roll))
			expect.equal(data.pity, 0)
		end
		local data = player()
		data.pity = 12
		Summon.roll(data, false, always(0.8))
		expect.equal(data.pity, 13)
	end)
	t.test("never more than 30 misses in a row over a long session", function()
		local data, rng = player(1e9), seeded(31)
		local misses, worst = 0, 0
		for _ = 1, 20000 do
			local _, result = Summon.roll(data, false, rng)
			misses = if GOOD[result.rarity] then 0 else misses + 1
			worst = math.max(worst, misses)
		end
		expect.equal(worst, 30)
	end)
	t.test("the guaranteed roll keeps the epic to legendary ratio", function()
		for lucky, odds in { [false] = Rarities.ODDS, [true] = Rarities.LUCKY_ODDS } do
			local got = shares(40000, lucky, Rarities.PITY, 2024)
			expect.equal(got.common, 0)
			expect.equal(got.rare, 0)
			local p = odds.legendary / (odds.epic + odds.legendary)
			expect.near(got.legendary, p, 4 * math.sqrt(p * (1 - p) / 40000))
		end
	end)
	t.test("new hero, then copies, then a refund", function()
		for _, case in { { 0.71, "rare" }, { 0.95, "epic" }, { 0.995, "legendary" } } do
			local def = Rarities.defs[case[2]]
			local data = player(1000)
			local _, first = Summon.roll(data, false, always(case[1]))
			expect.equal(first.rarity, case[2])
			expect.equal(first.isNew, true)
			expect.equal(first.refund, 0)
			expect.equal(data.heroes[first.heroId].copies, 0)
			expect.equal(data.heroes[first.heroId].champion, false)
			for i = 1, def.copies do
				data.pity = 0
				local _, copy = Summon.roll(data, false, always(case[1]))
				expect.equal(copy.isNew, false)
				expect.equal(copy.refund, 0)
				expect.equal(data.heroes[first.heroId].copies, i)
			end
			local before = data.stars
			local _, extra = Summon.roll(data, false, always(case[1]))
			expect.equal(extra.refund, def.refund)
			expect.equal(data.stars, before - 50 + def.refund)
			expect.equal(data.heroes[first.heroId].copies, def.copies)
		end
	end)
	t.test("a copy of a champion is refunded", function()
		local data = player(1000)
		local id = Heroes.STARTERS[1]
		expect.truthy(data.heroes[id].champion)
		local _, result = Summon.roll(data, false, always(0))
		expect.equal(result.heroId, id)
		expect.equal(result.refund, Rarities.defs.common.refund)
		expect.equal(data.heroes[id].copies, 0)
		expect.equal(data.stars, 950 + Rarities.defs.common.refund)
	end)
	t.test("a free summon is always a new hero of the lowest rarity left and joins an open team", function()
		local data = player(0)
		expect.falsy(Summon.free(data, always(0)))
		data.freeSummons = 9
		local seen = {}
		for i = 1, #Heroes.ORDER - #Heroes.STARTERS do
			local ok, result = Summon.free(data, always(0.99))
			expect.truthy(ok and result.isNew and not seen[result.heroId])
			seen[result.heroId] = true
			if i == 1 then
				expect.equal(result.rarity, "rare")
				expect.equal(result.joined, true)
				expect.equal(data.team[5], result.heroId)
			else
				expect.equal(result.joined, false, "the team was full")
			end
		end
		expect.equal(data.stars, 0)
		expect.falsy(Summon.free(data, always(0)))
		expect.equal(data.stars, Rarities.SUMMON_COST, "nothing new left, so the stars come back")
	end)
end
