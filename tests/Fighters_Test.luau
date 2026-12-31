-- The heroes that players are themselves: walking, blows, skills, health, and what a cheater would send.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local RunSim = require(Server.run.RunSim)
local Waves = require(Server.run.Waves)
local Fighters = require(Server.run.Fighters)
local Balance = require(Shared.config.Balance)
local Classes = require(Shared.config.Classes)

local function newRun(...)
	local sim = RunSim.new("SunnyVillage", "Normal", "story", function()
		return 0
	end)
	for i, class in { ... } do
		sim:addPlayer(i, "P" .. i, { team = { "BakerBram" }, heroes = { BakerBram = {} }, class = class })
	end
	return sim
end

-- An open wave without its own monsters.
local function field(sim)
	sim:startWave()
	sim.queue = { { at = 1e9, monster = "Blobbin", path = 1 } }
	sim:drainEvents()
end

local function monster(sim, kind, x, z)
	sim:_spawn({ monster = kind, path = 1, dist = 50 })
	local new = sim.monsters[#sim.monsters]
	new.hp, new.maxHp, new.x, new.z = 1e6, 1e6, x, z
	new.heldUntil, new.shield, new.armor = sim.time + 1e6, 0, 0
	return new
end

local function run(sim, seconds)
	for _ = 1, math.floor(seconds / Balance.TICK + 0.5) do
		sim:step(Balance.TICK)
	end
end

local function put(sim, user, x, z)
	local fighter = sim.fighters[user]
	fighter.x, fighter.z, fighter.toX, fighter.toZ = x, z, x, z
	return fighter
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

return function(t)
	local expect = t.expect
	t.test("a player is the class they picked, and a class that is not open becomes the first", function()
		local sim = newRun("Ranger", "Mage", nil, "Warrior")
		expect.equal(sim.fighters[1].classId, "Ranger")
		expect.equal(sim.fighters[2].classId, Classes.FIRST)
	end)
	t.test("an avatar that teleports does not take its hero along", function()
		local sim = newRun("Warrior")
		field(sim)
		local fighter = put(sim, 1, 0, 0)
		local speed = Classes.defs.Warrior.speed
		sim:walk(1, 70, 0, 1, 0)
		run(sim, 0.1)
		expect.truthy(fighter.x < speed, "no jump")
		run(sim, 0.9)
		expect.truthy(fighter.x <= speed * 2, "no faster than running")
		for _, bad in { 0 / 0, math.huge, "1", {} } do
			sim:walk(1, bad, bad, bad, bad)
		end
		run(sim, 5)
		expect.near(fighter.x, 70, 0.01)
		sim:walk(1, 1e5, -1e5, 0, 0)
		run(sim, 60)
		expect.truthy(fighter.x <= 100 and fighter.z >= -100, "stays in the arena")
		expect.truthy(fighter.lookX == fighter.lookX)
		sim:walk(9, 1, 1, 1, 1) -- somebody who is not here
	end)
	t.test("the warrior hits the group in front, not what is far away", function()
		local sim = newRun("Warrior")
		field(sim)
		put(sim, 1, 0, 0)
		local a, b, far =
			monster(sim, "Blobbin", 5, 0), monster(sim, "Blobbin", 7, 3), monster(sim, "Blobbin", 30, 0)
		expect.truthy(sim:attack(1))
		local blow = events(sim, "blow")[1]
		expect.equal(#blow.targets, 2)
		local spec = Classes.defs.Warrior.attack
		expect.near(1e6 - a.hp, Waves.baseHp("SunnyVillage", "Normal", 1, 1) * spec.power, 0.01)
		expect.truthy(b.hp < 1e6)
		expect.equal(far.hp, 1e6)
		expect.near(sim.players[1].damage, 2e6 - a.hp - b.hp, 0.01, "counts for the player")
	end)
	t.test("spamming attack is never faster than the class", function()
		for _, class in { "Warrior", "Ranger" } do
			local sim = newRun(class)
			field(sim)
			put(sim, 1, 0, 0)
			monster(sim, "Blobbin", 5, 0)
			local count = 0
			for _ = 1, 100 do
				for _ = 1, 3 do
					count += if sim:attack(1) then 1 else 0
				end
				sim:step(0.1)
			end
			expect.truthy(count <= math.ceil(10 / Classes.defs[class].attack.interval) + 1, class .. count)
			expect.truthy(count >= math.floor(10 / Classes.defs[class].attack.interval) - 1, class .. count)
		end
	end)
	t.test("every third blow is heavier", function()
		local sim = newRun("Warrior")
		field(sim)
		put(sim, 1, 0, 0)
		local m, lost = monster(sim, "Blobbin", 5, 0), {}
		for i = 1, 3 do
			local before = m.hp
			m.x, m.z = 5, 0
			sim:attack(1)
			lost[i] = before - m.hp
			run(sim, 0.6)
		end
		expect.near(lost[1], lost[2], 0.01)
		expect.near(lost[3], lost[1] * Classes.defs.Warrior.attack.heavy, 0.01)
	end)
	t.test("the ranger shoots far, through a few, and looks first where the player looks", function()
		local sim = newRun("Ranger")
		field(sim)
		put(sim, 1, 0, 0)
		local behind = monster(sim, "Blobbin", -10, 0)
		local line = {}
		for i = 1, 5 do
			line[i] = monster(sim, "Blobbin", 10 + i * 6, 0)
		end
		sim:walk(1, 0, 0, 1, 0)
		expect.truthy(sim:attack(1))
		local spec = Classes.defs.Ranger.attack
		expect.equal(#events(sim, "blow")[1].targets, spec.pierce + 1)
		expect.equal(behind.hp, 1e6)
		expect.truthy(line[3].hp < 1e6 and line[4].hp == 1e6)
	end)
	t.test("skills: a cooldown that leaving does not reset, and arrows rain on the biggest group", function()
		local sim = newRun("Warrior", "Ranger")
		field(sim)
		put(sim, 1, 0, 0)
		put(sim, 2, 0, 0)
		expect.falsy(sim:skill(2), "nothing to shoot at")
		local m = monster(sim, "Blobbin", 8, 0)
		monster(sim, "Blobbin", 40, 0)
		local b = monster(sim, "Blobbin", 42, 0)
		expect.truthy(sim:skill(1))
		expect.truthy(m.hp < 1e6)
		expect.falsy(sim:skill(1), "cooldown")
		sim:removePlayer(1)
		expect.falsy(sim:attack(1), "gone")
		sim:addPlayer(1, "P1", { team = { "BakerBram" }, heroes = { BakerBram = {} }, class = "Warrior" })
		expect.falsy(sim:skill(1), "still the cooldown")
		sim.fighters[1].autoAt, sim.fighters[2].autoAt = math.huge, math.huge -- only the rain counts here
		local before = m.hp
		expect.truthy(sim:skill(2))
		run(sim, 4)
		expect.truthy(b.hp < 1e6)
		expect.equal(m.hp, before)
		expect.equal(#events(sim, "rain"), Classes.defs.Ranger.skill.pulses)
		run(sim, 12)
		expect.truthy(sim:skill(1))
	end)
	t.test("monsters hurt, a beaten hero is out for a while and comes back whole", function()
		local sim = newRun("Warrior")
		field(sim)
		local fighter = put(sim, 1, 0, 0)
		local m = monster(sim, "Blobbin", 2, 0)
		run(sim, 1)
		expect.equal(fighter.hp, fighter.maxHp, "a held monster can't hit")
		m.heldUntil = 0
		m.def = table.clone(m.def)
		m.def.speed = 0
		put(sim, 1, 90, 0)
		run(sim, 0.1)
		put(sim, 1, m.x, m.z)
		fighter.hp = 1
		run(sim, 0.5)
		expect.equal(#events(sim, "down"), 1)
		expect.equal(fighter.x, sim.spawn[1])
		expect.falsy(sim:attack(1), "knocked out")
		expect.falsy(sim:skill(1), "knocked out")
		sim:walk(1, 0, 0, 0, 1)
		run(sim, Classes.DOWN_TIME)
		expect.equal(fighter.hp, fighter.maxHp)
		expect.equal(#events(sim, "up"), 1)
		expect.truthy(sim:attack(1))
	end)
	t.test("health comes back after a while without a scratch, a slam takes a bite", function()
		local sim = newRun("Ranger")
		local fighter = sim.fighters[1]
		Fighters.slam(sim, fighter.x, fighter.z, 10)
		expect.truthy(fighter.hp < fighter.maxHp)
		local hp = fighter.hp
		run(sim, 1)
		expect.equal(fighter.hp, hp)
		run(sim, 12)
		expect.equal(fighter.hp, fighter.maxHp)
	end)
	t.test("damage grows with the game speed, so a hero keeps up", function()
		local lost = {}
		for i, speed in { 1, 2 } do
			local sim = newRun("Warrior")
			field(sim)
			sim:setSpeed(speed)
			put(sim, 1, 0, 0)
			local m = monster(sim, "Blobbin", 5, 0)
			sim:attack(1)
			lost[i] = 1e6 - m.hp
		end
		expect.near(lost[2], lost[1] * 2, 0.01)
	end)

	t.test("a hero attacks alone when the player does not, about half as hard", function()
		local function dealt(class, manual)
			local sim = newRun(class)
			field(sim)
			local fighter = put(sim, 1, 0, 0)
			local target = monster(sim, "Blobbin", 5, 0)
			for _ = 1, 100 do
				fighter.hp = fighter.maxHp
				target.x, target.z = 5, 0
				if manual then
					sim:attack(1)
				end
				sim:step(Balance.TICK)
			end
			return 1e6 - target.hp
		end
		for _, class in { "Warrior", "Ranger" } do
			local alone, manual = dealt(class, false), dealt(class, true)
			expect.truthy(alone > 0)
			expect.truthy(alone < manual * 0.65 and alone > manual * 0.35)
		end
	end)

	t.test(
		"a hero does not attack alone out of reach, while knocked out, or right after the player",
		function()
			local sim = newRun("Warrior")
			field(sim)
			local fighter = put(sim, 1, 0, 0)
			local target = monster(sim, "Blobbin", 40, 0)
			run(sim, 2)
			expect.equal(#events(sim, "blow"), 0)
			target.x = 5
			sim:attack(1)
			run(sim, 0.8)
			local list = events(sim, "blow")
			expect.equal(#list, 1)
			expect.equal(list[1].auto, nil)
			fighter.downLeft = 5
			run(sim, 3)
			expect.equal(#events(sim, "blow"), 0)
		end
	)
end
