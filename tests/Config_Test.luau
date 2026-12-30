local Shared = game:GetService("ReplicatedStorage").Shared
local Heroes = require(Shared.config.Heroes)
local Monsters = require(Shared.config.Monsters)
local Maps = require(Shared.config.Maps)
local Rarities = require(Shared.config.Rarities)

local function distToSegment(p, a, b)
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((p[1] - a[1]) * dx + (p[2] - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((p[1] - a[1] - t * dx) ^ 2 + (p[2] - a[2] - t * dz) ^ 2)
end

return function(t)
	local expect = t.expect
	t.test("odds add up to 100", function()
		for _, odds in { Rarities.ODDS, Rarities.LUCKY_ODDS } do
			local sum = 0
			for _, v in odds do
				sum += v
			end
			expect.equal(sum, 100)
		end
	end)
	t.test("shown odds switch to the guarantee when pity is reached", function()
		expect.equal(Rarities.current(Rarities.ODDS, 29), Rarities.ODDS)
		local odds = Rarities.current(Rarities.ODDS, 30)
		expect.near(odds.epic, 87.5)
		expect.near(odds.legendary, 12.5)
		expect.equal(odds.common + odds.rare, 0)
	end)
	t.test("every hero is complete and priced between 100 and 450", function()
		expect.equal(#Heroes.ORDER, 8)
		for _, id in Heroes.ORDER do
			local def = Heroes.defs[id]
			expect.equal(#def.forms, 4)
			expect.equal(#def.formNames, 4)
			expect.truthy(def.cost >= 100 and def.cost <= 450)
			expect.truthy(Rarities.defs[def.rarity])
			for form = 2, 4 do
				expect.truthy(def.forms[form].damage > def.forms[form - 1].damage)
			end
		end
	end)
	t.test("every rarity has at least one hero", function()
		local seen = {}
		for _, def in Heroes.defs do
			seen[def.rarity] = true
		end
		for _, rarity in Rarities.ORDER do
			expect.truthy(seen[rarity])
		end
	end)
	t.test("map monsters exist", function()
		for _, map in Maps.defs do
			for _, id in map.monsters do
				expect.truthy(Monsters[id])
			end
		end
	end)
	t.test("slots stay off the path, apart from each other and inside the arena", function()
		for mapId, map in Maps.defs do
			local halfX, halfZ = Maps.half(mapId)
			for i, slot in map.slots do
				if math.abs(slot[1]) > halfX - 4 or math.abs(slot[2]) > halfZ - 4 then
					error(`{mapId} slot {i} outside arena`)
				end
				for _, path in map.paths do
					for s = 1, #path - 1 do
						local d = distToSegment(slot, path[s], path[s + 1])
						if d < Maps.PATH_WIDTH / 2 + 3 then
							error(`{mapId} slot {i} is {d} from the path`)
						end
					end
				end
				for j = i + 1, #map.slots do
					local o = map.slots[j]
					if math.sqrt((slot[1] - o[1]) ^ 2 + (slot[2] - o[2]) ^ 2) < 8 then
						error(`{mapId} slots {i} and {j} overlap`)
					end
				end
			end
		end
	end)
	t.test("every next map is at least as big and starts with more coins", function()
		local lastSize, lastCoins = 0, 0
		for _, id in Maps.ORDER do
			local x, z = Maps.half(id)
			expect.truthy(x * z >= lastSize)
			expect.truthy(Maps.defs[id].startCoins > lastCoins)
			lastSize, lastCoins = x * z, Maps.defs[id].startCoins
		end
	end)
	t.test("every path ends at the crystal", function()
		for _, map in Maps.defs do
			for _, path in map.paths do
				expect.deepEqual(path[#path], map.crystal)
			end
		end
	end)
end
