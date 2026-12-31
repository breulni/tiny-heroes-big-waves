-- Relics, monster abilities, targeting, Last Stand and BECOME your heroes.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local RunSim = require(Server.run.RunSim)
local Relics = require(Server.run.Relics)
local Balance = require(Shared.config.Balance)
local RelicConfig = require(Shared.config.Relics)
local Monsters = require(Shared.config.Monsters)
local Heroes = require(Shared.config.Heroes)

local TEAM = { "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta", "PiratePip" }
local function loadout()
	local heroes = {}
	for _, id in TEAM do
		heroes[id] = { champion = true }
	end
	return { team = table.clone(TEAM), heroes = heroes }
end
local function newRun(players, map, difficulty)
	local sim = RunSim.new(map or "SunnyVillage", difficulty or "Normal", "story", function()
		return 0
	end)
	for i = 1, players or 1 do
		sim:addPlayer(i, "P" .. i, loadout())
	end
	return sim
end
local function run(sim, seconds)
	for _ = 1, math.floor(seconds / Balance.TICK + 0.5) do
		sim:step(Balance.TICK)
	end
end
local function events(sim, kind)
	local list = {}
	for _, event in sim:drainEvents() do
		if event.t == kind then
			table.insert(list, event)
		end
	end
	return list
end
-- A field without a wave. The queue holds one far away entry, so the wave never ends by itself.
local function field(sim)
	sim.phase = "wave"
	sim.queue = { { monster = "Blobbin", path = 1, at = 1e9 } }
	sim.queueIndex = 1
end
local function monster(sim, kind, dist, hp, still)
	sim:_spawn({ monster = kind, path = 1, dist = dist })
	local m = sim.monsters[#sim.monsters]
	if hp then
		m.hp, m.maxHp = hp, hp
	end
	if still then
		m.def = table.clone(m.def)
		m.def.speed = 0
	end
	sim:_locate(m)
	return m
end
local function hero(sim, heroId, slot)
	sim.coins = 1e6
	local ok, id = sim:place(1, heroId, slot)
	assert(ok, id)
	return sim.towers[id]
end
local CREDIT = { pierce = 1 }
local function hurt(sim, tower, m, amount)
	require(Server.run.Combat).damage(sim, tower, m, amount, CREDIT)
end

return function(t)
	local expect = t.expect

	t.test("three different relics are offered after the right waves and time waits", function()
		local sim = newRun()
		sim.wave = RelicConfig.AFTER_WAVES[1]
		sim:startWave()
		sim.queue = {}
		sim:step(0.1)
		local choice = sim.relicChoice
		expect.equal(#choice.options, 3)
		expect.truthy(choice.options[1] ~= choice.options[2] and choice.options[2] ~= choice.options[3])
		local prep = sim.prepLeft
		run(sim, 5)
		expect.equal(sim.prepLeft, prep)
		expect.falsy(sim:startWave(), "no wave while choosing")
		for _, bad in { 0, 4, 1.5, "1", {} } do
			expect.falsy(sim:chooseRelic(1, bad))
		end
		expect.falsy(sim:chooseRelic(9, 1), "stranger")
		expect.truthy(sim:chooseRelic(1, 2))
		expect.truthy(sim.relics[choice.options[2]])
		expect.falsy(sim:chooseRelic(1, 1), "only one per offer")
	end)
	t.test("a team votes; silence takes the first option", function()
		local sim = newRun(3)
		sim.relicChoice = { options = { "HawkEye", "WarDrum", "TwinFangs" }, left = 5, votes = {} }
		sim:chooseRelic(1, 2)
		sim:chooseRelic(2, 3)
		expect.truthy(sim.relicChoice, "waits for the third")
		sim:chooseRelic(3, 3)
		expect.truthy(sim.relics.TwinFangs)
		sim.relicChoice = { options = { "HawkEye", "WarDrum" }, left = 1, votes = {} }
		run(sim, 1.2)
		expect.truthy(sim.relics.HawkEye)
	end)
	t.test("every relic can be won and an owned one is never offered", function()
		local sim = newRun()
		hero(sim, "BakerBram", 1)
		field(sim)
		for _, id in RelicConfig.ORDER do
			sim:_gainRelic(id)
		end
		expect.equal(#Relics.offer(sim, math.random), 0)
		for _ = 1, 12 do
			monster(sim, "Blobbin", 20)
		end
		run(sim, 10)
	end)
	t.test("relics do what their text says", function()
		local sim = newRun()
		field(sim)
		local tower = hero(sim, "BakerBram", 1)
		local plain = monster(sim, "Blobbin", 60, 1000, true)
		hurt(sim, tower, plain, 100)
		expect.near(plain.hp, 900)

		sim:_gainRelic("LoneWolf")
		hurt(sim, tower, plain, 100)
		expect.near(plain.hp, 900 - 145)
		sim.relics = {}
		Relics.refresh(sim)

		sim:_gainRelic("FrostBrand")
		plain.slowUntil = sim.time + 1
		hurt(sim, tower, plain, 100)
		expect.near(plain.hp, 755 - 125)
		sim.relics = {}

		sim:_gainRelic("Headsman")
		local weak = monster(sim, "Blobbin", 60, 1000, true)
		hurt(sim, tower, weak, 860)
		expect.equal(weak.hp, 0)
		local boss = monster(sim, "Grumblestump", 60, 1000, true)
		hurt(sim, tower, boss, 900)
		expect.truthy(boss.hp > 0, "bosses are never executed")
		sim.relics = {}

		sim:_gainRelic("EmberHeart")
		local burning = monster(sim, "Blobbin", 60, 100, true)
		burning.burnUntil = sim.time + 1
		local before = plain.hp
		hurt(sim, tower, burning, 200)
		expect.near(before - plain.hp, 25)

		local range = 20
		expect.near(Relics.range(sim, range), 20)
		sim:_gainRelic("HawkEye")
		expect.near(Relics.range(sim, range), 23)

		local coins = sim.coins
		sim.cleared = 5
		sim:_gainRelic("WarChest")
		expect.equal(sim.coins - coins, 300)
	end)
	t.test("shield absorbs, revive rises once, split leaves children that pay little", function()
		local sim = newRun(1, "ShatteredCrown")
		field(sim)
		local tower = hero(sim, "BakerBram", 1)
		local knight = monster(sim, "FallenKnight", 30)
		local shield = knight.shield
		expect.near(shield, knight.maxHp * Monsters.FallenKnight.shield)
		hurt(sim, tower, knight, shield)
		expect.equal(knight.hp, knight.maxHp)
		expect.equal(#events(sim, "shieldBreak"), 1)

		local husk = monster(sim, "Husk", 30)
		hurt(sim, tower, husk, 1e9)
		expect.near(husk.hp, husk.maxHp * Monsters.Husk.revive)
		expect.falsy(husk.gone)
		local kills = sim.kills
		hurt(sim, tower, husk, 1e9)
		expect.truthy(husk.gone)
		expect.equal(sim.kills, kills + 1)

		local before = #sim.monsters
		local shell = monster(sim, "MagmaShell", 30)
		hurt(sim, tower, shell, 1e9)
		expect.equal(#sim.monsters, before + 3)
		expect.near(sim.monsters[#sim.monsters].coinFactor, shell.coinFactor * 0.25)
	end)
	t.test("a slam is announced, stuns nearby heroes, and stunned heroes do nothing", function()
		local sim = newRun()
		field(sim)
		local tower = hero(sim, "BakerBram", 1)
		local boss = monster(sim, "Grumblestump", 12, 1e9, true)
		boss.slamIn = 1.5
		sim:drainEvents()
		run(sim, 0.6)
		expect.equal(#events(sim, "windup"), 1)
		run(sim, 1.2)
		expect.truthy(tower.stunnedUntil > sim.time)
		sim:drainEvents()
		run(sim, 0.5)
		expect.equal(#events(sim, "attack"), 0)
		tower.specialAt = 0
		expect.falsy(sim:special(1, tower.id))
	end)
	t.test("a held boss neither slams nor summons, an enraged one runs", function()
		local sim = newRun()
		field(sim)
		local boss = monster(sim, "QueenIgnara", 30, 1000, true)
		boss.slamIn, boss.summonIn = 0.1, 0.1
		boss.heldUntil = sim.time + 100
		run(sim, 2)
		expect.equal(#sim.monsters, 1)
		boss.heldUntil = 0
		boss.hp = 100
		run(sim, 0.3)
		expect.truthy(boss.enraged)
		expect.truthy(#sim.monsters > 1)
	end)
	t.test("targeting picks strongest, fastest or nearest", function()
		local sim = newRun()
		field(sim)
		local tower = hero(sim, "FisherFinn", 1)
		local Combat = require(Server.run.Combat)
		local strong = monster(sim, "Stumpling", 12, 900, true)
		local fast = monster(sim, "Scamper", 14, 50, true)
		fast.def.speed = 14
		local ahead = monster(sim, "Blobbin", 18, 100, true)
		local function first()
			return Combat.inRange(sim, tower, 60)[1]
		end
		expect.equal(first(), ahead)
		for _, bad in { "weird", 1, {} } do
			expect.falsy(sim:target(1, tower.id, bad))
		end
		expect.falsy(sim:target(2, tower.id, "strong"), "not your hero")
		expect.truthy(sim:target(1, tower.id, "strong"))
		expect.equal(first(), strong)
		sim:target(1, tower.id, "fast")
		expect.equal(first(), fast)
		sim:target(1, tower.id, "near")
		tower.x, tower.z = ahead.x, ahead.z
		expect.equal(first(), ahead)
	end)
	t.test("Last Stand throws monsters back once, but not on Nightmare", function()
		for _, case in { { "Normal", true }, { "Nightmare", false } } do
			local sim = newRun(1, nil, case[1])
			field(sim)
			local other = monster(sim, "Blobbin", 100, 1e9, true)
			sim.lives = Balance.LAST_STAND_LIVES + 1
			sim:_leak(monster(sim, "Blobbin", 5))
			expect.equal(sim.lastStandUsed, case[2])
			expect.equal(other.dist < 100, case[2])
			local dist = other.dist
			sim:_leak(monster(sim, "Blobbin", 5))
			expect.equal(other.dist, dist)
		end
	end)
	t.test("calling a wave early pays for the time that is left", function()
		local sim = newRun()
		expect.equal(sim:earlyBonus(), 0, "not before the first wave")
		sim.wave, sim.prepLeft = 4, 5
		local bonus, coins = sim:earlyBonus(), sim.coins
		expect.truthy(bonus > 0)
		sim:startWave()
		expect.equal(sim.coins, coins + bonus)
		expect.equal(sim:earlyBonus(), 0)
	end)
	t.test("a player becomes a hero, walks no faster than allowed and goes home after", function()
		local sim = newRun(2)
		field(sim)
		local tower = hero(sim, "BakerBram", 1)
		local x, z = tower.x, tower.z
		expect.falsy(sim:possess(2, tower.id), "not your hero")
		expect.falsy(sim:strike(1), "not a hero yet")
		expect.truthy(sim:possess(1, tower.id))
		expect.falsy(sim:possess(1, tower.id), "already")
		sim:steer(1, 1000, 0)
		run(sim, 0.5)
		expect.near(tower.x - x, Balance.DRIVE_SPEED * 0.5, 0.01)
		for _, bad in { 0 / 0, math.huge, "1", {} } do
			sim:steer(1, bad, 0)
		end
		sim:steer(2, -1, 0)
		run(sim, 5)
		expect.truthy(tower.x - x < Balance.DRIVE_SPEED * 1.3, "stops without new directions")
		for _ = 1, 100 do
			sim:steer(1, 1, 1)
			run(sim, 0.5)
		end
		expect.truthy(tower.x <= 78 and tower.z <= 48, "stays in the arena")
		expect.truthy(sim:release(1))
		expect.equal(tower.x, x)
		expect.equal(tower.z, z)
		expect.falsy(sim:release(1))
	end)
	t.test("a strike hits in front, has a cooldown, and a leaving player lets go", function()
		local sim = newRun(2)
		field(sim)
		local tower = hero(sim, "BlacksmithBerta", 1)
		sim:possess(1, tower.id)
		local m = monster(sim, "Blobbin", 40, 1e6, true)
		tower.x, tower.z = m.x, m.z
		sim:drainEvents()
		expect.truthy(sim:strike(1))
		expect.truthy(m.hp < 1e6)
		expect.equal(#events(sim, "strike"), 1)
		expect.falsy(sim:strike(1), "cooldown")
		run(sim, Balance.STRIKE_COOLDOWN + 0.1)
		expect.truthy(sim:strike(1))
		sim:removePlayer(1)
		expect.equal(tower.driver, nil)
		expect.truthy(sim:possess(2, tower.id), "the team takes over")
		expect.truthy(sim:sell(2, tower.id))
		expect.falsy(sim:strike(2))
	end)
	t.test("changing hero does not give a new strike", function()
		local sim = newRun(1)
		field(sim)
		local a, b = hero(sim, "BlacksmithBerta", 1), hero(sim, "BakerBram", 2)
		sim:possess(1, a.id)
		expect.truthy(sim:strike(1))
		expect.truthy(sim:possess(1, b.id), "straight from one hero to the next")
		expect.equal(a.driver, nil)
		expect.falsy(sim:strike(1), "still waiting")
		sim:release(1)
		sim:possess(1, a.id)
		expect.falsy(sim:strike(1), "letting go does not help either")
		run(sim, Balance.STRIKE_COOLDOWN + 0.1)
		expect.truthy(sim:strike(1))
	end)
	t.test("a hunter leaves its spot for a monster, stays near home and walks back", function()
		local sim = newRun(1)
		field(sim)
		local tower = hero(sim, "BlacksmithBerta", 1)
		local hunt = tower.def.hunt
		local x, z = tower.x, tower.z
		local m = monster(sim, "Blobbin", 0, 1e6, true)
		local function to(distance)
			m.x, m.z = x + distance, z
			sim._locate = function() end
		end
		to(hunt.leash + 5)
		run(sim, 3)
		expect.equal(tower.x, x, "too far away")
		to(hunt.leash - 2)
		run(sim, 0.5)
		expect.near(tower.x - x, hunt.speed * 0.5, 0.01)
		run(sim, 4)
		expect.truthy(m.hp < 1e6, "it fights there")
		expect.truthy(tower.x - x < hunt.leash)
		tower.stunnedUntil = sim.time + 2
		to(5)
		local stood = tower.x
		run(sim, 1)
		expect.equal(tower.x, stood, "stunned")
		m.hp, m.gone = 0, true
		run(sim, 6)
		expect.near(tower.x, x, 0.3)
		expect.near(tower.z, z, 0.3)
	end)
	t.test("a hunter lives where its player left it", function()
		local sim = newRun(1)
		field(sim)
		local tower = hero(sim, "BlacksmithBerta", 1)
		local x = tower.x
		sim:possess(1, tower.id)
		sim:steer(1, 1, 0)
		run(sim, 0.5)
		sim:release(1)
		local left = tower.x
		expect.near(left - x, Balance.DRIVE_SPEED * 0.5, 0.01)
		run(sim, 2)
		expect.equal(tower.x, left)
		expect.falsy(sim:place(1, "BakerBram", 1), "its spot stays taken")
		expect.truthy(sim:sell(1, tower.id))
		expect.truthy(sim:place(1, "BakerBram", 1))
	end)
	t.test("three heroes hunt, the others hold their spot", function()
		local hunters = 0
		for _, def in Heroes.defs do
			hunters += if def.hunt then 1 else 0
		end
		expect.equal(hunters, 3)
		local sim = newRun(1)
		field(sim)
		local tower = hero(sim, "BakerBram", 1)
		local x = tower.x
		monster(sim, "Blobbin", 60, 1e6, true)
		run(sim, 3)
		expect.equal(tower.x, x)
	end)
end
