-- What a client hears about a run.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local StateView = require(Server.run.StateView)
local Rules = require(Shared.config.Rules)
local Field = require(script.Parent.lib.Field)

return function(t)
	local expect = t.expect

	t.test("a fresh run tells its character, the next one, and no rule on Normal", function()
		local sim = Field.new({ classes = { "Warrior" } })
		local view = StateView.of(sim)
		expect.equal(view.character, "horde")
		expect.equal(view.nextCharacter, "horde")
		expect.equal(view.rule, nil)
		expect.equal(view.stormLeft, 0)
		expect.deepEqual(view.players, { { userId = 1, name = "P1", bond = 0 } })
		sim.wave = sim.totalWaves
		view = StateView.of(sim)
		expect.equal(view.character, "final")
		expect.equal(view.nextCharacter, nil)
		sim = Field.new({ mode = "endless", classes = { "Warrior" } })
		sim.wave = 8
		expect.truthy(StateView.of(sim).nextCharacter, "endless never ends")
	end)
	t.test("seconds of roots, stuns and storms are real seconds", function()
		local sim = Field.new({ map = "SunTombs", difficulty = "Hard", classes = { "Warrior" } })
		local tower = Field.tower(sim, 1, "BakerBram", 1)
		sim:setSpeed(2)
		tower.stunnedUntil, tower.rootedUntil = sim.time + 4, sim.time + 10
		sim.stormUntil, tower.near = sim.time + 20, true
		sim.players[1].bond = 12.9
		local view = StateView.of(sim)
		local seen = view.towers[tostring(tower.id)]
		expect.equal(view.rule, "sandstorm")
		expect.near(view.stormLeft, 10, 1e-9)
		expect.near(seen.stunnedLeft, 2, 1e-9)
		expect.near(seen.rootedLeft, 5, 1e-9)
		expect.equal(seen.near, true)
		expect.equal(view.players[1].bond, 12)
	end)
	t.test("a real storm shows up in the state and is pushed when it starts", function()
		local sim = Field.new({ map = "SunTombs", difficulty = "Hard", classes = { "Warrior" } })
		Field.tower(sim, 1, "BakerBram", 1)
		sim.wave = 2
		Field.open(sim)
		sim.dirty = false
		Field.run(sim, Rules.defs.sandstorm.first + 0.2)
		expect.truthy(sim.dirty)
		expect.truthy(StateView.of(sim).stormLeft > 20)
		sim:removePlayer(1)
		expect.deepEqual(StateView.of(sim).players, {})
	end)
end
