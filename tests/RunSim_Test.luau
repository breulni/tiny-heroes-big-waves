local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local RunSim = require(Server.run.RunSim)
local Waves = require(Server.run.Waves)
local Maps = require(Shared.config.Maps)
local Balance = require(Shared.config.Balance)
local HeroStats = require(Shared.HeroStats)
local PathMath = require(Shared.PathMath)

local TEAM = { "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta" }
local function loadout(extra)
	local heroes, team = {}, table.clone(TEAM)
	for _, id in TEAM do
		heroes[id] = { champion = id == "BakerBram" }
	end
	for _, id in extra or {} do
		heroes[id] = { champion = true }
		table.insert(team, id)
	end
	return { team = team, heroes = heroes }
end
local function newRun(players, difficulty, mode, map)
	local sim = RunSim.new(map or "SunnyVillage", difficulty or "Normal", mode or "story")
	for i = 1, players or 1 do
		sim:addPlayer(i, "P" .. i, loadout())
	end
	return sim
end
local function run(sim, seconds)
	for _ = 1, seconds / Balance.TICK do
		sim:step(Balance.TICK)
	end
end
local function eventsOf(sim, kind)
	local list = {}
	for _, event in sim:drainEvents() do
		if event.t == kind then
			table.insert(list, event)
		end
	end
	return list
end
-- Puts one monster on the field without a wave.
local function monster(sim, kind, dist, hp)
	sim.phase = "wave"
	sim.queue = {}
	sim.queueIndex = 1
	sim:_spawn({ monster = kind, path = 1, at = 0 })
	local m = sim.monsters[#sim.monsters]
	m.dist = dist or 0
	if hp then
		m.hp, m.maxHp = hp, hp
	end
	sim:_locate(m)
	return m
end

return function(t)
	local expect = t.expect

	t.test("solo starts with the coins of the map, 20 lives, wave 1 in prep", function()
		local sim = newRun()
		expect.equal(sim.coins, 500)
		expect.equal(sim.lives, 20)
		expect.equal(sim.phase, "prep")
		expect.equal(sim.totalWaves, 10)
	end)
	t.test("placing pays the cost and takes the slot", function()
		local sim = newRun()
		local ok, id = sim:place(1, "BakerBram", 1)
		expect.truthy(ok)
		expect.equal(sim.coins, 350)
		expect.equal(sim.slots[1], id)
		expect.falsy(sim:place(1, "FisherFinn", 1))
		expect.equal(sim.coins, 350)
	end)
	t.test("placing refuses everything a cheater could send", function()
		local sim = newRun()
		for _, slot in { 0, -1, 1.5, 999, "1", {}, 0 / 0, math.huge } do
			expect.falsy(sim:place(1, "BakerBram", slot))
		end
		expect.falsy(sim:place(1, "BakerBram", nil))
		for _, hero in { "DragonPupDodo", "nope", 5, {} } do
			expect.falsy(sim:place(1, hero, 1))
		end
		expect.falsy(sim:place(1, nil, 1))
		expect.falsy(sim:place(99, "BakerBram", 1))
		expect.equal(sim.coins, 500)
		expect.equal(next(sim.towers), nil)
	end)
	t.test("coins never go below zero", function()
		local sim = newRun()
		expect.truthy(sim:place(1, "BakerBram", 1))
		expect.truthy(sim:place(1, "BakerBram", 2))
		expect.truthy(sim:place(1, "BakerBram", 3))
		expect.falsy(sim:place(1, "FisherFinn", 4))
		expect.equal(sim.coins, 50)
	end)
	t.test("upgrade costs follow GAME.md and evolution needs the unlock", function()
		local sim = newRun()
		sim.coins = 10000
		local _, bram = sim:place(1, "BakerBram", 1)
		local _, finn = sim:place(1, "FisherFinn", 2)
		local before = sim.coins
		expect.truthy(sim:upgrade(1, bram))
		expect.equal(before - sim.coins, 225)
		before = sim.coins
		expect.truthy(sim:upgrade(1, bram))
		expect.equal(before - sim.coins, 375)
		expect.truthy(sim:upgrade(1, bram))
		expect.equal(sim.towers[bram].level, 4)
		expect.falsy(sim:upgrade(1, bram))
		sim:upgrade(1, finn)
		sim:upgrade(1, finn)
		expect.falsy(sim:upgrade(1, finn))
		expect.equal(sim.towers[finn].level, 3)
		for _, bad in { "1", 1.5, -1, {} } do
			expect.falsy(sim:upgrade(1, bad))
		end
	end)
	t.test("selling refunds half and frees the slot, once", function()
		local sim = newRun()
		local _, id = sim:place(1, "BakerBram", 1)
		expect.truthy(sim:sell(1, id))
		expect.equal(sim.coins, 425)
		expect.equal(sim.slots[1], nil)
		expect.falsy(sim:sell(1, id))
		expect.equal(sim.coins, 425)
	end)
	t.test("the first wave starts by itself and only one wave runs at a time", function()
		local sim = newRun()
		run(sim, Balance.FIRST_PREP_TIME + 0.5)
		expect.equal(sim.phase, "wave")
		expect.falsy(sim:startWave())
	end)
	t.test("a normal leak costs 1, mini boss 5, final boss everything", function()
		local sim = newRun()
		monster(sim, "Blobbin", 1e4)
		sim:step(0.1)
		expect.equal(sim.lives, 19)
		monster(sim, "Grumblestump", 1e4)
		sim:step(0.1)
		expect.equal(sim.lives, 14)
		monster(sim, "KingMossback", 1e4)
		sim:step(0.1)
		expect.equal(sim.lives, 0)
		expect.equal(sim.phase, "lost")
	end)
	t.test("doing nothing loses and the run ends cleanly", function()
		local sim = newRun()
		run(sim, 900)
		expect.equal(sim.phase, "lost")
		expect.equal(#sim.monsters, 0)
		expect.falsy(sim:place(1, "BakerBram", 1))
		expect.falsy(sim:startWave() and sim.phase ~= "lost")
	end)
	t.test("clearing the last wave wins", function()
		local sim = newRun()
		sim.wave = sim.totalWaves
		sim:startWave()
		sim.queue = {}
		sim:step(0.1)
		expect.equal(sim.phase, "won")
	end)
	t.test("mini boss every 5 waves, final boss on the last wave, 18 percent growth", function()
		expect.equal(Waves.kind("SunnyVillage", 5), "mini")
		expect.equal(Waves.kind("SunnyVillage", 10), "final")
		expect.equal(Waves.kind("VolcanoPath", 10), "mini")
		expect.equal(Waves.kind("VolcanoPath", 20), "final")
		expect.equal(Waves.kind("VolcanoPath", 7), "normal")
		expect.near(
			Waves.baseHp("SunnyVillage", "Normal", 2, 1) / Waves.baseHp("SunnyVillage", "Normal", 1, 1),
			1.18,
			1e-9
		)
		local finals = 0
		for _, entry in Waves.build("SunnyVillage", 20) do
			if entry.monster == "KingMossback" then
				finals += 1
			end
		end
		expect.equal(finals, 1)
	end)
	t.test("every wave up to 100 builds on every map and uses every path", function()
		for _, map in Maps.ORDER do
			for wave = 1, 100 do
				local list = Waves.build(map, wave)
				expect.truthy(#list > 0 and #list <= 42)
				for i = 2, #list do
					expect.truthy(list[i].at >= list[i - 1].at)
				end
			end
		end
		local seen = {}
		for _, entry in Waves.build("FrozenHarbor", 1) do
			seen[entry.path] = true
		end
		expect.truthy(seen[1] and seen[2])
	end)
	t.test("monster health and coins scale with players", function()
		local solo, duo =
			Waves.baseHp("SunnyVillage", "Normal", 3, 1), Waves.baseHp("SunnyVillage", "Normal", 3, 2)
		expect.near(duo / solo, 1 + Balance.COOP_HP_PER_PLAYER, 1e-9)
		expect.equal(newRun(2).coins, 500 + math.floor(500 * Balance.COOP_COIN_PER_PLAYER))
	end)
	t.test("leaving and rejoining never creates coins", function()
		local sim = newRun(2)
		local coins = sim.coins
		for _ = 1, 10 do
			sim:removePlayer(2)
			expect.truthy(sim:addPlayer(2, "P2", loadout()))
		end
		sim:removePlayer(2)
		sim:addPlayer(3, "P3", loadout())
		expect.equal(sim.coins, coins)
	end)
	t.test("start coins of friends who leave before wave 1 go away, even when spent", function()
		local sim = newRun(4)
		expect.equal(sim.coins, 500 + 3 * 325)
		for id = 2, 4 do
			sim:removePlayer(id)
		end
		expect.equal(sim.coins, 500)
		sim = newRun(2)
		sim.coins = 0 -- everything spent
		sim:removePlayer(2)
		sim:_earn(200)
		expect.equal(sim.coins, 0)
		sim:_earn(200)
		expect.equal(sim.coins, 75)
	end)
	t.test("late joiners bring their coins with the next wave", function()
		local sim = newRun(1)
		sim:startWave()
		sim:addPlayer(2, "P2", loadout())
		expect.equal(sim.coins, 500)
		sim.phase, sim.wave = "prep", 2
		sim:startWave()
		expect.equal(sim.coins, 825)
	end)
	t.test("bounties match the head count at spawn, not at the kill", function()
		local sim = newRun(1)
		local m = monster(sim, "Blobbin", 5)
		for id = 2, 4 do
			sim:addPlayer(id, "P" .. id, loadout())
		end
		local solo = newRun(1)
		local n = monster(solo, "Blobbin", 5)
		expect.equal(m.coinFactor, n.coinFactor)
	end)
	t.test("only a whole wave counts as presence", function()
		local sim = newRun(1)
		sim:startWave()
		sim:addPlayer(2, "P2", loadout())
		sim.queue, sim.monsters = {}, {}
		sim:step(0.1)
		expect.equal(sim.players[1].wavesPresent, 1)
		expect.equal(sim.players[2].wavesPresent, 0)
	end)
	t.test("a run holds four players and nobody twice", function()
		local sim = newRun(4)
		expect.falsy(sim:addPlayer(5, "P5", loadout()))
		sim:removePlayer(4)
		expect.falsy(sim:addPlayer(3, "P3", loadout()))
		expect.truthy(sim:addPlayer(5, "P5", loadout()))
	end)
	t.test("heroes of a player who left keep fighting and the team may manage them", function()
		local sim = newRun(2)
		local _, id = sim:place(2, "BakerBram", 1)
		expect.falsy(sim:sell(1, id))
		expect.falsy(sim:upgrade(1, id))
		sim:removePlayer(2)
		sim.coins = 1000
		expect.falsy(sim:upgrade(2, id))
		expect.truthy(sim:upgrade(1, id))
		monster(sim, "Blobbin", 8, 1e6)
		run(sim, 1)
		expect.truthy(sim.towers[id].damage > 0)
		sim:addPlayer(2, "P2", loadout())
		expect.falsy(sim:sell(1, id))
		expect.truthy(sim:sell(2, id))
	end)
	t.test("the run survives when everyone leaves mid wave", function()
		local sim = newRun(2)
		sim:place(1, "BakerBram", 1)
		sim:startWave()
		run(sim, 5)
		sim:removePlayer(1)
		sim:removePlayer(2)
		run(sim, 5)
		expect.truthy(sim:addPlayer(1, "P1", loadout()))
	end)
	t.test("specials respect the cooldown and need monsters", function()
		local sim = newRun()
		local _, id = sim:place(1, "BakerBram", 2)
		expect.falsy(sim:special(1, id))
		sim.time += 100
		local ok, message = sim:special(1, id)
		expect.falsy(ok)
		expect.equal(message, "No monsters in range.")
		local m = monster(sim, "Blobbin", 20, 1e6)
		expect.truthy(sim:special(1, id))
		expect.truthy(m.hp < 1e6)
		expect.falsy(sim:special(1, id))
	end)
	t.test("specials also go off alone: later, weaker, and not for one ordinary monster", function()
		local function dealt(auto)
			local sim = newRun()
			local _, id = sim:place(1, "BakerBram", 2)
			local tower = sim.towers[id]
			tower.timer = 1e9 -- only the special
			local a, b = monster(sim, "Blobbin", 20, 1e6), monster(sim, "Blobbin", 20, 1e6)
			a.heldUntil, b.heldUntil = 1e9, 1e9
			tower.specialAt = sim.time
			if auto then
				sim:_autoSpecial(tower)
				expect.equal(a.hp, 1e6, "the player goes first")
				sim.time += Balance.AUTO_SPECIAL_WAIT
				b.hp = 0
				sim.monsters[2] = nil
				sim:_autoSpecial(tower)
				expect.equal(a.hp, 1e6, "waits for a crowd")
				b.hp = 1e6
				sim.monsters[2] = b
				sim:_autoSpecial(tower)
				expect.truthy(tower.specialAt > sim.time, "cooldown")
				expect.equal(sim.players[1].specials, 0, "not counted as pressed")
			else
				expect.truthy(sim:special(1, id))
			end
			return 1e6 - a.hp, tower.stats.damage
		end
		local own, before = dealt(false)
		local alone, after = dealt(true)
		expect.near(alone, own * Balance.AUTO_SPECIAL_POWER, 0.01)
		expect.equal(before, after)
	end)
	t.test("ground heroes cannot hit flying monsters", function()
		local sim = newRun(1, "Normal", "story", "VolcanoPath")
		local _, bram = sim:place(1, "BakerBram", 1)
		local _, finn = sim:place(1, "FisherFinn", 2)
		local m = monster(sim, "AshBat", 12, 1e6)
		run(sim, 2)
		expect.equal(sim.towers[bram].damage, 0)
		expect.truthy(sim.towers[finn].damage > 0)
		expect.truthy(m.hp < 1e6)
	end)
	t.test("armor reduces damage, the blacksmith ignores it", function()
		local function damageBy(hero)
			local sim = newRun(1, "Normal", "story", "VolcanoPath")
			local _, id = sim:place(1, hero, 1)
			sim.towers[id].timer = 0
			local m = monster(sim, "MagmaShell", 9, 1e6)
			sim:step(0.1)
			return 1e6 - m.hp
		end
		expect.near(damageBy("BakerBram"), HeroStats.form("BakerBram", 1).damage * 0.55, 1e-3)
		expect.truthy(damageBy("BlacksmithBerta") > HeroStats.form("BlacksmithBerta", 1).damage)
	end)
	t.test("holding heroes can never lock a monster in place forever", function()
		local sim = newRun(1)
		sim.players[1].loadout = loadout({ "GardenerGwen" })
		sim.coins = 1e6
		for slot = 1, #sim.map.slots do
			local _, id = sim:place(
				1,
				({ "FisherFinn", "GardenerGwen", "BlacksmithBerta", "BakerBram" })[slot % 4 + 1],
				slot
			)
			for _ = 1, 3 do
				sim:upgrade(1, id)
			end
		end
		local m = monster(sim, "Blobbin", 0, 1e12)
		for _ = 1, 600 do
			for id in sim.towers do
				sim:special(1, id)
			end
			run(sim, 1)
			if m.gone then
				break
			end
		end
		expect.truthy(m.gone)
	end)
	t.test("every special of every hero and form runs without errors", function()
		for _, id in require(Shared.config.Heroes).ORDER do
			local sim = newRun()
			sim.players[1].loadout = loadout({ id })
			sim.coins = 1e6
			local _, tower = sim:place(1, id, 2)
			for _ = 1, 4 do
				sim.time += 100
				for d = 14, 30, 2 do
					monster(sim, "Blobbin", d)
				end
				expect.truthy(sim:special(1, tower))
				run(sim, 1)
				sim:upgrade(1, tower)
			end
		end
	end)
	t.test("full win pays full stars, losing pays little, presence counts", function()
		local sim = newRun(2, "Hard", "story", "VolcanoPath")
		sim.phase = "won"
		sim.cleared = 20
		sim.players[1].wavesPresent = 20
		sim.players[2].wavesPresent = 1
		expect.equal(sim:reward(1).stars, 80)
		expect.equal(sim:reward(1).luckyTickets, 1)
		expect.equal(sim:reward(2).stars, 13, "a tenth extra for a real teammate")
		expect.equal(sim:reward(2).luckyTickets, 0)
		expect.equal(sim:reward(42).stars, 0)
		sim.phase = "lost"
		expect.equal(sim:reward(1).stars, 48)
		sim.players[2].wavesPresent = 0
		expect.equal(sim:reward(2).stars, 0)
		sim.phase = "wave"
		expect.equal(sim:reward(1).stars, 0)
	end)
	t.test("joining by wave 3 still earns the full reward", function()
		local sim = newRun(1)
		sim.phase = "won"
		sim.players[1].wavesPresent = 8
		expect.equal(sim:reward(1).stars, 20)
	end)
	t.test("endless goes past wave 20 and caps its stars", function()
		local sim = newRun(1, "Normal", "endless")
		sim.wave = 20
		sim:startWave()
		sim.queue = {}
		sim:step(0.1)
		expect.equal(sim.phase, "prep")
		expect.equal(sim.wave, 21)
		sim.phase = "lost"
		sim.players[1].wavesPresent = 500
		expect.equal(sim:reward(1).stars, 150)
	end)
	t.test("speed only accepts the listed values", function()
		local sim = newRun()
		for _, bad in { 0, -1, 100, "1.25", {} } do
			expect.falsy(sim:setSpeed(bad))
		end
		expect.truthy(sim:setSpeed(1.5))
	end)
	t.test("path positions start, turn and end where the map says", function()
		local path = PathMath.compile({ { 0, 0 }, { 10, 0 }, { 10, 5 } })
		expect.equal(path.length, 15)
		local x, z = PathMath.at(path, 12)
		expect.near(x, 10)
		expect.near(z, 2)
		x, z = PathMath.at(path, 99)
		expect.near(x, 10)
		expect.near(z, 5)
		x, z = PathMath.at(path, -5)
		expect.near(x, 0)
	end)
	t.test("overdrive needs a full charge, a wave and a player in the run", function()
		local sim = newRun()
		sim.energy = 1
		expect.falsy(sim:overdrive(1), "not in prep")
		monster(sim, "Blobbin", 0, 1e9)
		sim.energy = 0.99
		expect.falsy(sim:overdrive(1))
		sim.energy = 1
		expect.falsy(sim:overdrive(9), "stranger")
		expect.truthy(sim:overdrive(1))
		expect.equal(sim.energy, 0)
		expect.falsy(sim:overdrive(1), "only once per charge")
		expect.equal(#eventsOf(sim, "overdrive"), 1)
		sim.energy = 1
		sim:removePlayer(1)
		expect.falsy(sim:overdrive(1), "left the run")
	end)
	t.test("overdrive doubles attacks and ends by itself", function()
		local function attacks(boosted)
			local sim = newRun()
			sim:place(1, "BakerBram", 1)
			local m = monster(sim, "Blobbin", 12, 1e9)
			m.def = table.clone(m.def)
			m.def.speed = 0
			if boosted then
				sim.energy = 1
				sim:overdrive(1)
			end
			run(sim, Balance.OVERDRIVE_TIME)
			local during = #eventsOf(sim, "attack")
			run(sim, Balance.OVERDRIVE_TIME)
			return during, #eventsOf(sim, "attack")
		end
		local plain = attacks(false)
		local during, after = attacks(true)
		expect.truthy(plain > 0)
		expect.truthy(math.abs(during - plain * Balance.OVERDRIVE_RATE) <= 1, `{during} against {plain}`)
		expect.truthy(math.abs(after - plain) <= 1)
	end)
	t.test("kills charge overdrive up to full, but not while it runs", function()
		local sim = newRun()
		sim:_charge(nil)
		expect.near(sim.energy, Balance.OVERDRIVE_PER_KILL)
		for _ = 1, 200 do
			sim:_charge("mini")
		end
		expect.equal(sim.energy, 1)
		monster(sim, "Blobbin", 0, 1e9)
		sim:overdrive(1)
		sim:_charge("final")
		expect.equal(sim.energy, 0)
	end)
	t.test("extra gates open on their wave and are announced two waves ahead", function()
		for _, mapId in { "VolcanoPath", "ShatteredCrown", "BlackMire", "SunTombs", "AbyssGate" } do
			local map = Maps.defs[mapId]
			local sim = newRun(1, "Normal", "story", mapId)
			for index, opens in map.opensAt do
				for _, spawn in Waves.build(mapId, opens - 1) do
					expect.truthy(spawn.path ~= index, "gate still closed")
				end
				local seen = false
				for _, spawn in Waves.build(mapId, opens) do
					seen = seen or spawn.path == index
				end
				expect.truthy(seen, "gate open")
				for _, case in { { opens - 2, 1 }, { opens - 1, 0 }, { opens, 1 }, { opens + 1, 0 } } do
					sim.wave = case[1]
					sim:drainEvents()
					sim:_announceGates()
					local count = 0
					for _, event in eventsOf(sim, "gate") do
						count += if event.path == index then 1 else 0
					end
					expect.equal(count, case[2])
				end
			end
		end
	end)
end
