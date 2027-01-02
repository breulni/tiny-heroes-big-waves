-- SUNDER, IGNITE, MARK and LIGHT: what a hero does for the defenders.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Combat = require(Server.run.Combat)
local Classes = require(Shared.config.Classes)
local Field = require(script.Parent.lib.Field)

local PLAIN = { pierce = 1 }
local OPEN = 100 * (1 + Classes.defs.Warrior.bond.bonus) -- a hit of 100 on a sundered monster

local function field(...)
	return Field.open(Field.new({ classes = { ... } }))
end
-- What one hit of 100 by this defender takes from the monster.
local function hit(sim, tower, monster)
	local before = monster.hp
	Combat.damage(sim, tower, monster, 100, PLAIN)
	return before - monster.hp
end
-- Poison of a defender, 100 damage left.
local function poison(sim, tower, monster)
	Combat.burn(sim, tower, monster, 50, 2)
end

return function(t)
	local expect = t.expect

	t.test("the third blow of a Warrior sunders: defenders deal more, and only for a while", function()
		local sim = field("Warrior")
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		tower.timer = 1e9
		Field.put(sim, 1, 0, 0)
		local near, far = Field.monster(sim, nil, 5, 0), Field.monster(sim, nil, 60, 0)
		sim:attack(1)
		expect.near(hit(sim, tower, near), 100, 1e-6)
		sim:attack(1)
		sim.fighters[1].blow = 0
		sim.fighters[1].attackAt = 0
		sim:drainEvents()
		Field.combo(sim, 1)
		local event = Field.events(sim, "sunder")[1]
		expect.deepEqual(event.targets, { near.id })
		expect.equal(event.user, 1)
		expect.near(hit(sim, tower, near), OPEN, 1e-6)
		expect.near(hit(sim, tower, far), 100, 1e-6)
		expect.near(sim.players[1].bond, OPEN - 100, 1e-6)
		Field.run(sim, Classes.defs.Warrior.bond.time + 0.1)
		expect.near(hit(sim, tower, near), 100, 1e-6)
		expect.near(sim.players[1].bond, OPEN - 100, 1e-6)
	end)
	t.test("sunder does nothing for the hero itself, and fighting alone never sunders", function()
		local sim = field("Warrior")
		local fighter = Field.put(sim, 1, 0, 0)
		local m = Field.monster(sim, nil, 5, 0)
		fighter.autoAt = 0
		Field.run(sim, 10)
		expect.equal(m.sunderUntil, 0)
		fighter.autoAt = 1e9
		Field.combo(sim, 1)
		expect.truthy(m.sunderUntil > sim.time)
		expect.near(hit(sim, fighter, m), 100, 1e-6)
		expect.equal(sim.players[1].bond, 0)
	end)
	t.test("two Warriors do not add up, and the last one gets the credit", function()
		local sim = field("Warrior", "Warrior")
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		tower.timer = 1e9
		Field.put(sim, 1, 0, 0)
		Field.put(sim, 2, 2, 0)
		local m = Field.monster(sim, nil, 5, 0)
		Field.combo(sim, 1)
		Field.combo(sim, 2)
		expect.near(hit(sim, tower, m), OPEN, 1e-6)
		expect.equal(sim.players[1].bond, 0)
		expect.near(sim.players[2].bond, OPEN - 100, 1e-6)
		sim:removePlayer(2) -- what was broken stays broken, also when the Warrior leaves
		expect.near(hit(sim, tower, m), OPEN, 1e-6)
		expect.near(sim.players[2].bond, 2 * (OPEN - 100), 1e-6)
	end)
	t.test("Earthbreaker sunders longer than a blow", function()
		local sim = field("Warrior")
		Field.put(sim, 1, 0, 0)
		local m = Field.monster(sim, nil, 10, 0)
		expect.truthy(sim:skill(1))
		expect.near(m.sunderUntil - sim.time, Classes.defs.Warrior.bond.skillTime, 1e-6)
		sim:setSpeed(2)
		m.sunderUntil = 0
		sim.fighters[1].skillAt = 0
		sim:skill(1)
		expect.near(m.sunderUntil - sim.time, Classes.defs.Warrior.bond.skillTime * 2, 1e-6, "real seconds")
	end)
	t.test("four Warriors that keep hitting never nail a monster to the ground", function()
		local sim = field("Warrior", "Warrior", "Warrior", "Warrior")
		local m = Field.monster(sim, nil, 5, 0, 1e9)
		local held = 0
		for i = 1, 4 do
			Field.put(sim, i, i - 3, 0)
		end
		for _ = 1, 300 do
			for i = 1, 4 do
				sim:attack(i)
			end
			sim:step(0.1)
			held += if sim.time < m.heldUntil then 1 else 0
		end
		expect.truthy(held > 0)
		expect.truthy(held < 120, `held {held} of 300 steps`)
	end)
	t.test("the fire of a Mage blows up the poison of a defender, once", function()
		local sim = field("Mage")
		local bea = Field.tower(sim, 1, "BeeKeeperBea", 1)
		bea.timer = 1e9
		Field.put(sim, 1, 0, 0)
		local a, b = Field.monster(sim, nil, 20, 0), Field.monster(sim, nil, 20, 6.5)
		local far = Field.monster(sim, nil, 20, 9)
		poison(sim, bea, a)
		expect.truthy(sim:attack(1))
		local event = Field.events(sim, "ignite")[1]
		expect.deepEqual(event.targets, { a.id, b.id })
		expect.equal(event.damage, 200)
		expect.near(1e6 - b.hp, 200, 1e-3) -- out of reach of the bolt itself
		expect.equal(far.hp, 1e6)
		expect.near(sim.players[1].bond, 100 + 200, 1e-3)
		expect.truthy(a.burnUntil <= sim.time, "the poison is gone")
		Field.run(sim, 1)
		sim:attack(1)
		expect.equal(#Field.events(sim, "ignite"), 0)
	end)
	t.test("only poison of a defender ignites, and poison of a sold one still does", function()
		local sim = field("Mage")
		local fighter = Field.put(sim, 1, 0, 0)
		local m = Field.monster(sim, nil, 20, 0)
		Combat.burn(sim, fighter, m, 50, 2)
		sim:attack(1)
		expect.equal(#Field.events(sim, "ignite"), 0)
		m.burnUntil = 0
		local bea = Field.tower(sim, 1, "BeeKeeperBea", 1)
		poison(sim, bea, m)
		sim:sell(1, bea.id)
		Field.run(sim, 1)
		sim:attack(1)
		expect.equal(#Field.events(sim, "ignite"), 1)
	end)
	t.test("a burning crowd does not go off as one endless chain", function()
		local sim = field("Mage", "Mage")
		sim:_gainRelic("EmberHeart") -- burning monsters explode when they die
		local bea = Field.tower(sim, 1, "BeeKeeperBea", 1)
		bea.timer = 1e9
		Field.put(sim, 1, 0, 0)
		Field.put(sim, 2, 0, 1)
		for i = 1, 30 do
			poison(sim, bea, Field.monster(sim, if i % 2 == 0 then "Husk" else nil, 20 + i % 5, i % 6, 60))
		end
		sim:drainEvents()
		sim:attack(1)
		sim:attack(2)
		expect.truthy(#Field.events(sim, "ignite") <= 2)
		for _, monster in sim.monsters do
			expect.truthy(monster.hp <= monster.maxHp)
		end
		Field.run(sim, 1)
	end)
	t.test("the third arrow marks one monster, a new mark takes the old one away", function()
		local sim = field("Ranger")
		local fighter = Field.put(sim, 1, 0, 0)
		local a = Field.monster(sim, nil, 20, 0)
		Field.combo(sim, 1)
		local event = Field.events(sim, "mark")[1]
		expect.equal(event.id, a.id)
		expect.truthy(a.markUntil > sim.time)
		local b = Field.monster(sim, nil, 0, 20)
		a.x = 200
		fighter.lookX, fighter.lookZ, fighter.blow = 0, 1, 0
		Field.run(sim, 0.6)
		Field.combo(sim, 1)
		expect.equal(a.markUntil, 0)
		expect.truthy(b.markUntil > sim.time)
	end)
	t.test(
		"every defender that can reach a marked monster shoots it, whatever it was told to like",
		function()
			local sim = field("Ranger")
			local finn = Field.tower(sim, 1, "FisherFinn", 1, 0, 0)
			local bram = Field.tower(sim, 1, "BakerBram", 2, 0, 0)
			local strong = Field.monster(sim, "Stumpling", 5, 0, 2e6)
			local marked = Field.monster(sim, "Blobbin", 15, 0)
			local function first(tower)
				return Combat.inRange(sim, tower, tower.stats.range)[1]
			end
			sim:target(1, finn.id, "strong")
			expect.equal(first(finn), strong)
			marked.mark, marked.markBy, marked.markUntil = 0.15, 1, sim.time + 5
			expect.equal(first(finn), marked)
			expect.equal(first(bram), marked)
			expect.near(hit(sim, finn, marked), 115, 1e-6)
			expect.near(sim.players[1].bond, 15, 1e-6)
			marked.flying = true
			expect.equal(first(bram), strong, "cannot hit what flies")
			marked.flying, marked.x = false, 21
			expect.equal(first(finn), strong, "out of range")
			marked.x = 15
			Field.run(sim, 5.1)
			expect.equal(first(finn), strong, "the mark is over")
		end
	)
	t.test("specials go for the mark as well", function()
		local sim = field("Ranger")
		local pip = Field.tower(sim, 1, "PiratePip", 1, 0, 0)
		local others = {}
		for i = 1, 3 do
			others[i] = Field.monster(sim, nil, i * 8, 0)
		end
		local marked = Field.monster(sim, nil, -20, 0)
		marked.mark, marked.markBy, marked.markUntil = 0.15, 1, sim.time + 5
		pip.specialAt = 0
		expect.truthy(sim:special(1, pip.id))
		expect.truthy(marked.hp < 1e6)
		for _, other in others do
			expect.equal(other.hp, 1e6)
		end
	end)
	t.test("a marked monster that dies leaves nothing behind", function()
		local sim = field("Ranger")
		local finn = Field.tower(sim, 1, "FisherFinn", 1, 0, 0)
		Field.put(sim, 1, 0, 0)
		local m = Field.monster(sim, nil, 15, 0)
		Field.combo(sim, 1)
		Combat.damage(sim, finn, m, 1e9, PLAIN)
		expect.truthy(m.gone)
		local other = Field.monster(sim, nil, 10, 0)
		Field.run(sim, 2)
		expect.truthy(other.hp < 1e6)
		sim.fighters[1].blow = 0
		Field.combo(sim, 1)
		expect.truthy(other.markUntil > sim.time)
	end)
	t.test("Arrow Storm marks the strongest monster in the rain, once", function()
		local sim = field("Ranger")
		Field.put(sim, 1, 0, 0)
		for i = 1, 3 do
			Field.monster(sim, nil, 30 + i, 0)
		end
		local strong = Field.monster(sim, nil, 36, 0, 5e6)
		expect.truthy(sim:skill(1))
		Field.run(sim, 4)
		local marks = Field.events(sim, "mark")
		expect.equal(#marks, 1)
		expect.equal(marks[1].id, strong.id)
	end)
	t.test("bonuses of several heroes multiply and each gets a fair share of the credit", function()
		local sim = field("Warrior", "Ranger", "Paladin")
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		local m = Field.monster(sim, nil, 5, 0)
		tower.blessed, tower.blessedBy = 1.15, 3
		m.sunder, m.sunderBy, m.sunderUntil = 0.4, 1, 1e9
		m.mark, m.markBy, m.markUntil = 0.15, 2, 1e9
		local dealt = hit(sim, tower, m)
		expect.near(dealt, 100 * 1.15 * 1.4 * 1.15, 1e-6)
		local players = sim.players
		expect.near(players[1].bond + players[2].bond + players[3].bond, dealt - 100, 1e-6)
		expect.near(players[2].bond, players[3].bond, 1e-6)
		expect.truthy(players[1].bond > players[2].bond)
	end)
	t.test("the bonus counts only for health that was really there", function()
		local sim = field("Warrior")
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		local m = Field.monster(sim, nil, 5, 0, 14)
		m.sunder, m.sunderBy, m.sunderUntil = 0.4, 1, 1e9
		hit(sim, tower, m)
		expect.near(sim.players[1].bond, 4, 1e-6)
	end)
end
