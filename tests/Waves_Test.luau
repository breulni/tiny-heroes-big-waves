-- Waves with a character: which one comes when, what is in it, and the shield wall.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Waves = require(Server.run.Waves)
local Combat = require(Server.run.Combat)
local Maps = require(Shared.config.Maps)
local Monsters = require(Shared.config.Monsters)
local WaveKinds = require(Shared.config.WaveKinds)
local Field = require(script.Parent.lib.Field)

local PLAIN = { pierce = 1 }

-- Health and bounties of a wave, without bosses and shields.
local function weigh(list)
	local health, bounty = 0, 0
	for _, entry in list do
		local def = Monsters[entry.monster]
		if not def.boss then
			health += def.hp * entry.health
			bounty += def.bounty * entry.worth
		end
	end
	return health, bounty
end
-- What the same wave weighed before waves had a character.
local function before(mapId, wave)
	local map = Maps.defs[mapId]
	local kind = Waves.kind(mapId, wave)
	local count = math.floor(math.min(8 + math.floor(wave * 0.8), 28) * (map.crowd or 1))
	count = math.floor(count * (if kind == "mini" then 0.6 elseif kind == "final" then 0.5 else 1))
	local health, bounty = 0, 0
	for i = 1, count do
		local name = map.monsters.basic
		if (wave >= 3 and wave % 3 == 0 and i % 2 == 0) or (wave >= 6 and i % 5 == 0) then
			name = map.monsters.fast
		elseif (wave >= 4 and i % 4 == 0) or (wave >= 12 and i % 4 == 2) then
			name = map.monsters.tank
		end
		health += Monsters[name].hp
		bounty += Monsters[name].bounty
	end
	return health, bounty
end
local function count(list, field, value)
	local found = 0
	for _, entry in list do
		found += if entry[field] == value then 1 else 0
	end
	return found
end

return function(t)
	local expect = t.expect

	t.test("in every three waves there is one for the hero and one for the defenders, endless too", function()
		for _, mapId in Maps.ORDER do
			local best = {}
			for wave = 1, 90 do
				local def = WaveKinds.defs[Waves.character(mapId, wave)]
				best[wave] = def.best
				if wave >= 5 then
					local seen = { [best[wave]] = true, [best[wave - 1]] = true, [best[wave - 2]] = true }
					expect.truthy(seen.hero and seen.defenders, `{mapId} wave {wave}`)
				end
			end
		end
	end)
	t.test("the first two waves are plain, and a wave never depends on what was asked before", function()
		expect.equal(Waves.character("SunnyVillage", 1), "horde")
		expect.equal(Waves.character("SunnyVillage", 2), "horde")
		expect.equal(count(Waves.build("SunnyVillage", 1), "monster", "Blobbin"), 8)
		expect.equal(count(Waves.build("SunnyVillage", 2), "monster", "Blobbin"), 9)
		local late = Waves.character("FrozenHarbor", 57)
		for wave = 1, 60 do
			Waves.character("FrozenHarbor", wave)
		end
		expect.equal(Waves.character("FrozenHarbor", 57), late)
		expect.deepEqual(Waves.build("AbyssGate", 11), Waves.build("AbyssGate", 11))
	end)
	t.test("bosses keep their wave, and every character has a name, a tip and an answer", function()
		for _, mapId in Maps.ORDER do
			expect.equal(Waves.character(mapId, 5), "mini")
			expect.equal(Waves.character(mapId, Waves.total(mapId)), "final")
			expect.equal(WaveKinds.title("final", mapId), Monsters[Maps.defs[mapId].monsters.final].name)
		end
		expect.equal(WaveKinds.title("rush", "SunnyVillage"), "Stampede")
		for _, def in WaveKinds.defs do
			expect.truthy(def.name and def.tip)
			expect.truthy(({ hero = true, defenders = true, both = true })[def.best])
		end
	end)
	t.test("only maps with fliers get wings, only waves with two gates a pincer", function()
		local winged, pincers = {}, 0
		for _, mapId in Maps.ORDER do
			for wave = 1, 40 do
				local character = Waves.character(mapId, wave)
				if character == "wings" then
					winged[mapId] = true
				elseif character == "pincer" then
					pincers += 1
					local sides = {}
					for _, entry in Waves.build(mapId, wave) do
						sides[entry.path] = (sides[entry.path] or 0) + 1
					end
					local used = 0
					for _ in sides do
						used += 1
					end
					expect.equal(used, 2, mapId)
				end
			end
		end
		expect.deepEqual(winged, { VolcanoPath = true, SunTombs = true })
		expect.truthy(pincers > 6)
	end)
	t.test("a character changes neither the health nor the coins of a wave much", function()
		for _, mapId in Maps.ORDER do
			for wave = 1, 30 do
				local health, bounty = weigh(Waves.build(mapId, wave))
				local oldHealth, oldBounty = before(mapId, wave)
				expect.truthy(
					math.abs(health / oldHealth - 1) <= 0.1001,
					`{mapId} {wave} {health} {oldHealth}`
				)
				expect.near(bounty, oldBounty, 1e-6)
			end
		end
	end)
	t.test("a stampede runs and is short, a wall has its brutes in front", function()
		local rush = Waves.build("SunnyVillage", 3)
		expect.truthy(count(rush, "monster", "Scamper") >= #rush * 0.8)
		expect.truthy(rush[#rush].at <= 6)
		local wall = Waves.build("SunnyVillage", 4)
		local last
		for i, entry in wall do
			expect.equal(entry.brace == true, entry.monster == "Stumpling")
			if entry.brace then
				expect.truthy(i == 1 or wall[i - 1].brace, "one closed row")
				last = entry.at
			end
		end
		expect.truthy(count(wall, "brace", true) >= 3 and last < 3)
	end)
	t.test("the shield of a wall: defenders scratch it, a hero smashes it, and it says so", function()
		local spec = WaveKinds.defs.wall.brace
		local sim = Field.open(Field.new({ classes = { "Warrior" } }))
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		local hero = Field.put(sim, 1, 60, 0)
		local function braced()
			local m = Field.monster(sim, "Stumpling", 0, 0, 1000)
			m.brace = 1000 * spec.share
			return m
		end
		local a = braced()
		Combat.damage(sim, tower, a, 100, PLAIN)
		expect.near(a.brace, 1000 * spec.share - 100 * spec.defender, 1e-6)
		expect.equal(a.hp, 1000)
		sim:drainEvents()
		Combat.damage(sim, hero, a, a.brace / spec.hero + 50, PLAIN)
		expect.equal(a.brace, 0)
		expect.near(a.hp, 950, 1e-6)
		expect.deepEqual(Field.events(sim, "braceBreak"), { { t = "braceBreak", id = a.id, user = 1 } })
		local b = braced()
		sim:drainEvents()
		Combat.damage(sim, tower, b, 1000 * spec.share / spec.defender + 1, PLAIN)
		expect.deepEqual(Field.events(sim, "braceBreak"), { { t = "braceBreak", id = b.id } })
	end)
	t.test("a wall really walks in with shields, and the wave event names the character", function()
		local sim = Field.new({ classes = { "Warrior" } })
		sim.wave = 4
		sim:startWave()
		local event = Field.events(sim, "wave")[1]
		expect.equal(event.character, "wall")
		Field.run(sim, 3)
		expect.equal(#Field.events(sim, "brace"), count(Waves.build("SunnyVillage", 4), "brace", true))
		expect.truthy(sim.monsters[1].brace > 0)
		sim.wave = 1
		expect.equal(Waves.build("SunnyVillage", 1)[1].brace, nil)
	end)
end
