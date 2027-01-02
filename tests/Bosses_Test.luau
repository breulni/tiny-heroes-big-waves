-- Final bosses: announced attacks, the ward, and the phases after it.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Combat = require(Server.run.Combat)
local Snapshot = require(Server.run.Snapshot)
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Monsters = require(Shared.config.Monsters)
local Field = require(script.Parent.lib.Field)

local WARD = Balance.WARD
local PLAIN = { pierce = 1 }

local function field(o)
	return Field.open(Field.new(o))
end
-- A final boss that does nothing by itself until a test says so.
local function boss(sim, kind, x, z)
	local m = Field.monster(sim, kind or "KingMossback", x or 0, z or 0, 1000)
	m.attackIn, m.summonIn = 1e9, nil
	return m
end
-- Starts this attack now.
local function attack(sim, m, kind)
	for i, spec in m.def.attacks do
		if spec.kind == kind then
			m.nextAttack = i
		end
	end
	m.attackIn = 0
	sim:step(0.1)
	return Field.events(sim, "windup")[1]
end
local function flags(sim, m)
	return buffer.readu8(Snapshot.encode(1, { m }, sim.time), 8)
end

return function(t)
	local expect = t.expect

	t.test("all seven final bosses have a slam, a line and spots, mini bosses keep their slam", function()
		for _, mapId in Maps.ORDER do
			local final, mini =
				Monsters[Maps.defs[mapId].monsters.final], Monsters[Maps.defs[mapId].monsters.mini]
			local seen = {}
			for _, spec in final.attacks do
				seen[spec.kind] = true
				expect.truthy(spec.time >= 0.9, mapId)
			end
			expect.truthy(seen.slam and seen.line and seen.spots, mapId)
			expect.truthy(final.attackEvery and final.slam.radius)
			expect.equal(mini.attacks, nil)
			expect.truthy(mini.slam.every)
		end
	end)
	t.test("the attacks take turns and each is on the ground for 0.9 real seconds, at every speed", function()
		for _, speed in { 1, 2 } do
			for _, kind in { "KingMossback", "Vorathos", "Akhemar" } do
				local sim = field({ classes = { "Warrior" } })
				sim:setSpeed(speed)
				local m = boss(sim, kind, 20, 0)
				Field.put(sim, 1, 60, 30)
				m.attackIn = 1
				sim:drainEvents()
				local said, real, order = nil, 0, {}
				for _ = 1, 400 do
					sim:step(0.1)
					real += 0.1
					for _, event in sim:drainEvents() do
						if event.t == "windup" then
							expect.equal(said, nil, "one at a time")
							said = real
							table.insert(order, event.shape or "slam")
							expect.truthy(event.time / speed >= 0.9)
						elseif event.t == "slam" or event.t == "strike" then
							expect.truthy(real - said >= 0.9 - 1e-6, `{kind} landed after {real - said}`)
							said = nil
						end
					end
				end
				expect.truthy(#order >= 4)
				for i, name in order do
					expect.equal(name, m.def.attacks[(i - 1) % 3 + 1].kind)
				end
			end
		end
	end)
	t.test("a line goes to the closest hero and hits who stays in it", function()
		local sim = field({ classes = { "Warrior", "Mage" } })
		local m = boss(sim, "KingMossback", 0, 0)
		local near, far = Field.put(sim, 1, 0, 20), Field.put(sim, 2, -30, 0)
		local inside = Field.tower(sim, 1, "BakerBram", 1, 2, 30)
		local beside = Field.tower(sim, 1, "BakerBram", 2, 12, 20)
		local event = attack(sim, m, "line")
		expect.equal(event.shape, "line")
		expect.near(event.toX, 0, 1e-6)
		expect.near(event.toZ, m.def.attacks[2].length, 1e-6)
		Field.run(sim, 1.5)
		local strike = Field.events(sim, "strike")[1]
		expect.equal(strike.shape, "line")
		expect.deepEqual(strike.towers, { inside.id })
		expect.truthy(near.hp < near.maxHp)
		expect.equal(far.hp, far.maxHp)
		expect.truthy(inside.stunnedUntil > sim.time and beside.stunnedUntil <= sim.time)
	end)
	t.test("whoever walks out of the line or the circle is not hurt", function()
		for _, kind in { "line", "slam", "spots" } do
			local sim = field({ classes = { "Warrior" } })
			local m = boss(sim, "KingMossback", 0, 0)
			local hero = Field.put(sim, 1, 0, 12)
			attack(sim, m, kind)
			sim:walk(1, 40, 12, 1, 0)
			Field.run(sim, 1.6)
			expect.equal(hero.hp, hero.maxHp, kind)
		end
	end)
	t.test("without a hero in reach the line goes to the busiest defender", function()
		local sim = field({ classes = { "Warrior" } })
		local m = boss(sim, "KingMossback", 0, 0)
		Field.put(sim, 1, 70, 0).downLeft = 100
		local lazy = Field.tower(sim, 1, "BakerBram", 1, 20, 0)
		local busy = Field.tower(sim, 1, "BakerBram", 2, 0, -20)
		lazy.damage, busy.damage = 1, 500
		expect.truthy(attack(sim, m, "line").toZ < 0)
		Field.run(sim, 1.5)
		expect.deepEqual(Field.events(sim, "strike")[1].towers, { busy.id })
	end)
	t.test("spots: one under every hero, the rest under defenders, and other ones the next time", function()
		local sim = field({ classes = { "Warrior", "Mage", "Ranger" } })
		local m = boss(sim, "KingMossback", 0, 0)
		for i = 1, 3 do
			Field.put(sim, i, -20 + i * 15, 30)
		end
		sim:removePlayer(3)
		local towers = {}
		for i = 1, 3 do
			towers[i] = Field.tower(sim, 1, "BakerBram", i, -30 + i * 18, -20)
			towers[i].damage = i
			towers[i].timer = 1e9
		end
		local event = attack(sim, m, "spots")
		expect.equal(#event.spots, 3)
		expect.deepEqual(
			{ event.spots[1], event.spots[2], event.spots[3] },
			{ { -5, 30 }, { 10, 30 }, { 24, -20 } }
		)
		Field.run(sim, 1.5)
		expect.deepEqual(Field.events(sim, "strike")[1].towers, { towers[3].id })
		expect.deepEqual(attack(sim, m, "spots").spots[3], { 6, -20 })
		-- sold while the circle is on the ground
		sim:sell(1, towers[2].id)
		Field.run(sim, 1.5)
		expect.deepEqual(Field.events(sim, "strike")[1].towers, {})
	end)
	t.test("four heroes get five spots, nobody at all gives none and no error", function()
		local sim = field({ classes = { "Warrior", "Mage", "Ranger", "Paladin" } })
		local m = boss(sim, "KingMossback", 0, 0)
		for i = 1, 4 do
			Field.put(sim, i, i * 20, 30)
			Field.tower(sim, 1, "BakerBram", i, i * 15, -20)
		end
		expect.equal(#attack(sim, m, "spots").spots, 5)
		Field.run(sim, 1.5)
		for i = 1, 4 do
			sim:removePlayer(i)
		end
		sim.towers = {}
		for _, kind in { "spots", "line", "slam" } do
			attack(sim, m, kind)
			Field.run(sim, 1.5)
		end
	end)
	t.test(
		"a boss that is held during the warning still strikes on time, one held before does not begin",
		function()
			local sim = field({ classes = { "Warrior" } })
			local m = boss(sim, "KingMossback", 0, 0)
			local hero = Field.put(sim, 1, 0, 12)
			m.heldUntil = sim.time + 3
			m.attackIn = 0
			Field.run(sim, 2)
			expect.equal(#Field.events(sim, "windup"), 0)
			m.heldUntil = 0
			attack(sim, m, "slam")
			m.heldUntil = sim.time + 100
			Field.run(sim, 1.2)
			expect.equal(#Field.events(sim, "slam"), 1)
			expect.truthy(hero.hp < hero.maxHp)
			Field.run(sim, 20)
			expect.equal(#Field.events(sim, "windup"), 0)
		end
	)
	t.test("the ward goes up at half health, whatever the size of the hit, and the boss waits", function()
		local sim = field({ classes = { "Warrior" } })
		local m = boss(sim, "KingMossback", 0, 0)
		m.def.speed = 5
		sim._locate = nil
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		tower.timer = 1e9
		sim:drainEvents()
		Combat.damage(sim, tower, m, 1e9, PLAIN)
		expect.equal(m.hp, 500)
		expect.equal(m.ward, 1000 * WARD.health)
		expect.equal(#Field.events(sim, "ward"), 1)
		expect.equal(flags(sim, m), 128)
		local dist = m.dist
		Field.run(sim, 3)
		expect.equal(m.dist, dist)
		expect.equal(#Field.events(sim, "ward"), 0)
	end)
	t.test("a hero breaks the ward: the boss reels, everybody hits harder, and then phase 2", function()
		local sim = field({ classes = { "Warrior" } })
		local m = boss(sim, "KingMossback", 0, 0)
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		local hero = Field.put(sim, 1, 60, 0)
		tower.timer = 1e9
		Combat.damage(sim, tower, m, 500, PLAIN)
		Combat.damage(sim, tower, m, 100, PLAIN)
		expect.near(m.ward, 100 - 100 * WARD.defender, 1e-6)
		Combat.damage(sim, hero, m, 79, PLAIN)
		expect.near(m.ward, 1, 1e-6)
		expect.equal(m.hp, 500, "the ward takes it all")
		sim:drainEvents()
		Combat.damage(sim, hero, m, 1e9, PLAIN)
		expect.equal(m.hp, 500, "nothing goes through with the last hit")
		local seen = {}
		for _, event in sim:drainEvents() do
			seen[event.t] = event
		end
		expect.equal(seen.wardBreak.user, 1)
		expect.equal(seen.wardBreak.time, WARD.reel)
		expect.equal(seen.phase.phase, 2)
		expect.equal(m.ward, 0)
		Combat.damage(sim, tower, m, 100, PLAIN)
		expect.near(m.hp, 350, 1e-6)
		Field.run(sim, WARD.reel + 0.1)
		Combat.damage(sim, tower, m, 100, PLAIN)
		expect.near(m.hp, 250, 1e-6)
		expect.equal(flags(sim, m), 0)
	end)
	t.test("defenders can finish a ward, but then nobody gets the credit", function()
		local sim = field({ classes = { "Warrior" } })
		local m = boss(sim, "KingMossback", 0, 0)
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		Combat.damage(sim, tower, m, 500, PLAIN)
		sim:drainEvents()
		Combat.damage(sim, tower, m, 1000 * WARD.health / WARD.defender + 1, PLAIN)
		local event = Field.events(sim, "wardBreak")[1]
		expect.truthy(event)
		expect.equal(event.user, nil)
	end)
	t.test("a ward that holds stuns every defender close by, after 9 real seconds", function()
		for _, speed in { 1, 2 } do
			local sim = field({ classes = { "Warrior" } })
			sim:setSpeed(speed)
			local m = boss(sim, "KingMossback", 0, 0)
			local near = Field.tower(sim, 1, "BakerBram", 1, 40, 0)
			local far = Field.tower(sim, 1, "BakerBram", 2, 50, 0)
			near.timer, far.timer = 1e9, 1e9
			Field.put(sim, 1, 70, 0)
			Combat.damage(sim, near, m, 500, PLAIN)
			Field.run(sim, WARD.time - 0.2)
			expect.equal(#Field.events(sim, "wardFail"), 0)
			Field.run(sim, 0.3)
			local events, phase = sim:drainEvents(), nil
			for _, event in events do
				if event.t == "wardFail" then
					expect.deepEqual(event.towers, { near.id })
				end
				phase = phase or event.t == "phase" and event.phase
			end
			expect.equal(phase, 2)
			expect.near(near.stunnedUntil - sim.time, WARD.stun, 0.4)
			expect.equal(m.hp, 500)
			expect.equal(m.reelUntil, nil)
		end
	end)
	t.test("only Nightmare has a third phase, and every phase attacks faster", function()
		for difficulty, last in { Normal = 2, Hard = 2, Nightmare = 3 } do
			local sim = field({ classes = { "Warrior" }, difficulty = difficulty })
			local m = boss(sim, "KingMossback", 0, 0)
			local hero = Field.put(sim, 1, 60, 0)
			local pace = {}
			for _ = 1, 3 do
				attack(sim, m, "slam")
				Field.run(sim, 1.2)
				pace[m.phase] = pace[m.phase] or m.attackIn
				m.attackIn = 1e9
				Combat.damage(sim, hero, m, 1e9, PLAIN)
				Combat.damage(sim, hero, m, 1e9, PLAIN)
				if m.gone then
					break
				end
				Field.run(sim, 3.1)
			end
			expect.equal(m.phase, last, difficulty)
			expect.truthy(m.gone)
			for phase = 2, last do
				expect.near(pace[phase], pace[phase - 1] / WARD.faster, 0.11)
			end
		end
	end)
	t.test("rising again and the ward leave each other alone", function()
		for _, difficulty in { "Normal", "Nightmare" } do
			local sim = field({ classes = { "Warrior" }, difficulty = difficulty, map = "ShatteredCrown" })
			local m = boss(sim, "CrownlessTyrant", 0, 0)
			local hero = Field.put(sim, 1, 60, 0)
			local order = {}
			for _ = 1, 12 do
				Combat.damage(sim, hero, m, 1e9, PLAIN)
				for _, event in sim:drainEvents() do
					if event.t == "ward" or event.t == "revive" or event.t == "death" then
						table.insert(order, event.t)
					end
				end
				if m.gone then
					break
				end
				expect.truthy(m.hp > 0)
			end
			expect.deepEqual(
				order,
				if difficulty == "Normal"
					then { "ward", "revive", "death" }
					else { "ward", "ward", "revive", "death" }
			)
		end
	end)
	t.test("poison and a pull do not get a boss past its ward", function()
		local sim = field({ classes = { "Warrior" } })
		local m = boss(sim, "KingMossback", 0, 0)
		local tower = Field.tower(sim, 1, "BeeKeeperBea", 1)
		tower.timer = 1e9
		Field.put(sim, 1, 60, 0)
		Combat.burn(sim, tower, m, 1e5, 2)
		Field.run(sim, 0.1)
		expect.equal(m.hp, 500)
		expect.truthy(m.ward > 0 or m.phase == 2)
	end)
	t.test("the player leaves while the ward is up: it simply runs out", function()
		local sim = field({ classes = { "Warrior" } })
		local m = boss(sim, "KingMossback", 0, 0)
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		Combat.damage(sim, tower, m, 500, PLAIN)
		sim:removePlayer(1)
		Field.run(sim, WARD.time + 0.2)
		expect.equal(m.phase, 2)
	end)
end
