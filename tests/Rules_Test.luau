-- The rule a map has on Hard and Nightmare: roots, sandstorm and shifting gates.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local RuleEngine = require(Server.run.RuleEngine)
local Combat = require(Server.run.Combat)
local Rules = require(Shared.config.Rules)
local Maps = require(Shared.config.Maps)
local Field = require(script.Parent.lib.Field)

-- A run on wave 2 or later with an open wave and three idle defenders on a row, 40 studs apart.
local function field(map, difficulty, classes, wave)
	local sim = Field.new({ map = map, difficulty = difficulty, classes = classes or { "Warrior" } })
	sim.wave = wave or 2
	local towers = {}
	for i = 1, 3 do
		towers[i] = Field.tower(sim, 1, "BakerBram", i, i * 40 - 80, -40)
		towers[i].damage = i * 100
		towers[i].timer = 1e9
	end
	for user in sim.fighters do
		Field.put(sim, user, 0, 40)
	end
	return Field.open(sim), towers
end
local function rooted(towers)
	local list = {}
	for i, tower in towers do
		if tower.rootedUntil then
			table.insert(list, i)
		end
	end
	return list
end

return function(t)
	local expect = t.expect
	local roots, storm = Rules.defs.roots, Rules.defs.sandstorm

	t.test("rules exist only on Hard and Nightmare, only for maps that have one, never in Endless", function()
		for _, mapId in Maps.ORDER do
			expect.equal(Rules.of(mapId, "Normal"), nil)
			for _, difficulty in { "Hard", "Nightmare" } do
				local rule = Rules.of(mapId, difficulty)
				expect.equal(rule ~= nil, Rules.MAPS[mapId] ~= nil)
				if rule then
					expect.equal(rule.id, Rules.MAPS[mapId])
					expect.equal(rule.strong, difficulty == "Nightmare")
					expect.truthy(#rule.name > 0 and #rule.text > 0)
				end
			end
		end
		expect.equal(Rules.of("Nowhere", "Hard"), nil)
		expect.truthy(Rules.of("SunnyVillage", "Hard").text ~= Rules.of("SunnyVillage", "Nightmare").text)
		expect.equal(Field.new({ mode = "endless", difficulty = "Hard" }).rule, nil)
		expect.equal(Field.new().rule, nil)
	end)

	t.test("roots take the best defender, and never the same one twice in a row", function()
		local sim, towers = field("SunnyVillage", "Hard")
		Field.run(sim, roots.first + 0.1)
		expect.deepEqual(rooted(towers), { 3 })
		local event = Field.events(sim, "rooted")[1]
		expect.equal(event.tower, towers[3].id)
		expect.equal(event.time, roots.time)
		Field.run(sim, roots.every + 0.2)
		expect.deepEqual(rooted(towers), { 2 })
		Field.run(sim, roots.every + 0.2)
		expect.deepEqual(rooted(towers), { 3 })
	end)
	t.test("two at once on Nightmare, none in the first wave, and one defender gets a break", function()
		local sim, towers = field("SunnyVillage", "Nightmare")
		Field.run(sim, roots.first + 0.1)
		expect.deepEqual(rooted(towers), { 2, 3 })
		sim, towers = field("SunnyVillage", "Hard", nil, 1)
		Field.run(sim, 20)
		expect.deepEqual(rooted(towers), {})
		sim, towers = field("SunnyVillage", "Hard")
		sim:sell(1, towers[1].id)
		sim:sell(1, towers[2].id)
		Field.run(sim, roots.first + 0.1)
		expect.truthy(towers[3].rootedUntil)
		Field.run(sim, roots.every + 0.2)
		expect.equal(towers[3].rootedUntil, nil)
		Field.run(sim, roots.every + 0.2)
		expect.truthy(towers[3].rootedUntil)
	end)
	t.test("a rooted defender does nothing, not even its special, until it gets loose by itself", function()
		local sim, towers = field("SunnyVillage", "Hard")
		local tower = towers[3]
		Field.run(sim, roots.first + 0.1)
		Field.monster(sim, nil, tower.x + 5, tower.z)
		Field.monster(sim, nil, tower.x + 5, tower.z)
		tower.timer, tower.specialAt = 0, 0
		expect.falsy(sim:special(1, tower.id))
		sim:drainEvents()
		Field.run(sim, roots.time - 0.5)
		expect.equal(#Field.events(sim, "attack"), 0)
		Field.run(sim, 1)
		expect.equal(tower.rootedUntil, nil)
		expect.truthy(tower.damage > 300)
		expect.truthy(sim:special(1, tower.id) or tower.specialAt > sim.time)
	end)
	t.test("a hero frees a defender by standing next to it for a whole second", function()
		for _, speed in { 1, 2 } do
			local sim, towers = field("SunnyVillage", "Hard")
			local tower = towers[3]
			Field.run(sim, roots.first + 0.1)
			sim:setSpeed(speed)
			Field.put(sim, 1, tower.x + roots.near - 1, tower.z)
			Field.run(sim, 0.7)
			expect.truthy(tower.rootedUntil)
			Field.put(sim, 1, 0, 40) -- walked away too soon: it starts all over
			Field.run(sim, 0.1)
			Field.put(sim, 1, tower.x + roots.near - 1, tower.z)
			Field.run(sim, 0.7)
			expect.truthy(tower.rootedUntil)
			sim:drainEvents()
			Field.run(sim, 0.4)
			expect.equal(tower.rootedUntil, nil)
			expect.deepEqual(Field.events(sim, "freed"), { { t = "freed", tower = tower.id, user = 1 } })
		end
	end)
	t.test("a blow close by cuts the roots at once, a blow from afar or a fast avatar does not", function()
		local sim, towers = field("SunnyVillage", "Hard")
		local tower = towers[3]
		Field.run(sim, roots.first + 0.1)
		-- a cheater says to be there already; the hero is still on the way
		sim:walk(1, tower.x, tower.z, 1, 0)
		sim:attack(1)
		Field.run(sim, 0.1)
		expect.truthy(tower.rootedUntil, "too far away")
		Field.put(sim, 1, tower.x - roots.reach + 1, tower.z)
		Field.run(sim, 0.6)
		expect.truthy(sim:attack(1))
		expect.equal(tower.rootedUntil, nil)
	end)
	t.test("a knocked out hero or somebody who left frees nobody", function()
		local sim, towers = field("SunnyVillage", "Hard", { "Warrior", "Mage" })
		local tower = towers[3]
		Field.run(sim, roots.first + 0.1)
		Field.put(sim, 1, tower.x, tower.z + 1).downLeft = 5
		Field.put(sim, 2, tower.x, tower.z - 1)
		sim:removePlayer(2)
		Field.run(sim, 2)
		expect.truthy(tower.rootedUntil)
	end)
	t.test("a rooted defender can be sold, and its spot is free for a new one", function()
		local sim, towers = field("SunnyVillage", "Hard")
		Field.run(sim, roots.first + 0.1)
		expect.truthy(sim:sell(1, towers[3].id))
		local ok, id = sim:place(1, "BakerBram", 3)
		expect.truthy(ok)
		expect.equal(sim.towers[id].rootedUntil, nil)
		Field.run(sim, 40)
	end)
	t.test("roots let go when the wave is over or the run is lost", function()
		local sim, towers = field("SunnyVillage", "Hard")
		Field.run(sim, roots.first + 0.1)
		sim:drainEvents()
		sim.queue = {}
		sim:step(0.1)
		expect.equal(sim.phase, "prep")
		expect.equal(towers[3].rootedUntil, nil)
		expect.equal(Field.events(sim, "freed")[1].user, nil)
	end)

	t.test("a storm blinds defenders, except close to a hero, and ends", function()
		local sim, towers = field("SunTombs", "Hard")
		local m = Field.monster(sim, nil, towers[1].x + towers[1].stats.range - 1, -40)
		local function sees()
			return #Combat.inRange(sim, towers[1], Combat.sight(sim, towers[1])) == 1
		end
		expect.truthy(sees())
		Field.run(sim, storm.first + 0.1)
		expect.deepEqual(Field.events(sim, "storm"), { { t = "storm", on = true, time = storm.time } })
		expect.falsy(sees())
		expect.falsy(towers[1].near)
		Field.put(sim, 1, towers[1].x, towers[1].z + storm.near - 1)
		sim:step(0.1)
		expect.truthy(towers[1].near)
		expect.falsy(towers[3].near)
		expect.truthy(sees())
		sim.fighters[1].downLeft = 5
		sim:step(0.1)
		expect.falsy(sees())
		Field.run(sim, storm.time)
		expect.deepEqual(Field.events(sim, "storm"), { { t = "storm", on = false, time = 0 } })
		expect.truthy(sees())
		expect.truthy(m.hp > 0)
	end)
	t.test("a storm every other wave on Hard, every wave and thicker on Nightmare", function()
		for difficulty, due in
			{ Hard = { [2] = true, [4] = true }, Nightmare = { [2] = true, [3] = true, [4] = true } }
		do
			for wave = 1, 4 do
				local sim, towers = field("SunTombs", difficulty, nil, wave)
				Field.run(sim, storm.first + 0.1)
				expect.equal(sim.stormUntil ~= nil, due[wave] == true, `{difficulty} {wave}`)
				if sim.stormUntil then
					expect.near(towers[3].sight, 1 - storm[difficulty].blind, 1e-9)
					-- cleared early: no storm while building
					sim.queue = {}
					sim:step(0.1)
					expect.equal(sim.stormUntil, nil)
					expect.equal(towers[3].sight, nil)
				end
			end
		end
	end)

	t.test("gates shift halfway, announced, and everything after that comes from the other gate", function()
		for difficulty, times in { Hard = 1, Nightmare = 2 } do
			for _, wave in { 3, 5, 7, 11 } do
				local sim = Field.new({ map = "AbyssGate", difficulty = difficulty, classes = { "Warrior" } })
				sim.wave = wave
				sim:startWave()
				sim:drainEvents()
				local shifts, to, since = {}, nil, nil
				for _ = 1, 200 do
					local pending = sim.ruleState.pending
					sim:step(0.1)
					if pending and not sim.ruleState.pending then
						to = pending.to
					end
					for _, event in sim:drainEvents() do
						if event.t == "shift" then
							expect.truthy(event.from ~= event.to)
							expect.truthy(table.find(Maps.openPaths("AbyssGate", wave), event.to))
							expect.truthy(since == nil or sim.waveTime - since >= event.time - 0.11)
							since = sim.waveTime
							table.insert(shifts, event)
						elseif event.t == "spawn" and to and not event.parent then
							expect.equal(event.path, to)
						end
					end
				end
				expect.equal(#shifts, times, `{difficulty} {wave}`)
			end
		end
	end)
	t.test("with one open gate nothing shifts", function()
		local sim = Field.new({ map = "AbyssGate", difficulty = "Hard", classes = { "Warrior" } })
		sim:startWave()
		Field.run(sim, 15)
		expect.equal(#Field.events(sim, "shift"), 0)
	end)
	t.test("everybody leaves in the middle of a rule: the run goes on", function()
		for _, mapId in { "SunnyVillage", "SunTombs", "AbyssGate" } do
			local sim = Field.new({ map = mapId, difficulty = "Nightmare", classes = { "Warrior" } })
			Field.tower(sim, 1, "BakerBram", 1)
			sim.wave = 6
			sim:startWave()
			Field.run(sim, 5)
			sim:removePlayer(1)
			Field.run(sim, 30)
			expect.truthy(sim:isOver() or sim.phase)
		end
		RuleEngine.waveOver(Field.new())
	end)
end
