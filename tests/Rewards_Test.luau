local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Rewards = require(Server.Rewards)
local PlayerData = require(Server.PlayerData)
local Daily = require(Server.Daily)
local RunSim = require(Server.run.RunSim)
local BattlePass = require(Shared.config.BattlePass)

local function dayWith(event)
	for day = 20000, 20010 do
		if Daily.questFor(day).event == event then
			return day
		end
	end
	error("no quest with event " .. event)
end
local WIN_DAY, WAVE_DAY = dayWith("win"), dayWith("wave")

local function player()
	local data = PlayerData.template()
	data.stars = 0
	return data
end
-- A finished run without playing it: sets what the simulation would have counted.
local function ended(phase, present, opts)
	opts = opts or {}
	local data = player()
	local sim = RunSim.new(opts.map or "SunnyVillage", opts.difficulty or "Normal", opts.mode or "story")
	sim:addPlayer(1, "A", PlayerData.loadout(data))
	sim.phase = phase
	sim.cleared = opts.cleared or present
	local p = sim.players[1]
	p.wavesPresent, p.kills, p.damage, p.placed = present, 12, 345.9, 4
	return sim, data
end
local function finish(sim, data, flags, day)
	return Rewards.finish(data, flags or {}, sim, 1, day or WIN_DAY)
end

return function(t)
	local expect = t.expect

	t.test("a cleared wave gives xp, a wave stat and quest progress", function()
		local data = player()
		for _ = 1, 3 do
			Rewards.waveCleared(data, WAVE_DAY)
		end
		expect.equal(data.stats.waves, 3)
		expect.equal(data.pass.xp, 3 * BattlePass.XP_PER_WAVE)
		expect.equal(data.quest.progress, 3)
		expect.equal(data.stars, 0)
	end)
	t.test("a win pays stars, records the map and unlocks the next", function()
		local sim, data = ended("won", 20)
		local result = finish(sim, data)
		expect.equal(result.won, true)
		expect.equal(result.stars, 30)
		expect.equal(data.stars, 30)
		expect.equal(data.luckyTickets, 0)
		expect.equal(data.stats.runs, 1)
		expect.equal(data.stats.wins, 1)
		expect.equal(data.stats.kills, 12)
		expect.equal(data.wins.SunnyVillage.Normal, true)
		expect.equal(data.pass.xp, BattlePass.XP_WIN)
		expect.equal(data.quest.progress, 1)
		expect.equal(result.unlocked, "Duskfall Village Hard, Frostbreak Harbor")
		expect.equal(result.wave, 20)
		expect.equal(result.totalWaves, 20)
		expect.equal(result.newBest, false)
		expect.deepEqual(result.stats, { kills = 12, damage = 345, placed = 4 })
	end)
	t.test("winning the same map again unlocks nothing new", function()
		local sim, data = ended("won", 20)
		finish(sim, data)
		local again = finish(sim, data)
		expect.equal(again.unlocked, nil)
		expect.equal(data.stats.wins, 2)
	end)
	t.test("winning the last map opens endless", function()
		local sim, data = ended("won", 20, { map = "VolcanoPath" })
		data.wins = { SunnyVillage = { Normal = true }, FrozenHarbor = { Normal = true } }
		local result = finish(sim, data)
		expect.truthy(string.find(result.unlocked, "Endless", 1, true))
	end)
	t.test("Hard and Nightmare pay more and give lucky tickets", function()
		for difficulty, expected in { Hard = { 60, 1 }, Nightmare = { 120, 2 } } do
			local sim, data = ended("won", 20, { difficulty = difficulty })
			local result = finish(sim, data)
			expect.equal(result.stars, expected[1])
			expect.equal(result.luckyTickets, expected[2])
			expect.equal(data.luckyTickets, expected[2])
		end
	end)
	t.test("double stars doubles stars only", function()
		local sim, data = ended("won", 20, { difficulty = "Hard" })
		local result = finish(sim, data, { doubleStars = true })
		expect.equal(result.stars, 120)
		expect.equal(data.stars, 120)
		expect.equal(data.luckyTickets, 1)
		sim, data = ended("lost", 20)
		expect.equal(finish(sim, data, { doubleStars = true }).stars, 14)
	end)
	t.test("a loss pays a little and records no win", function()
		local sim, data = ended("lost", 10)
		local result = finish(sim, data)
		expect.equal(result.won, false)
		expect.equal(result.stars, 3)
		expect.equal(data.stats.runs, 1)
		expect.equal(data.stats.wins, 0)
		expect.equal(next(data.wins), nil)
		expect.equal(data.pass.xp, 0)
		expect.equal(data.quest.progress, 0)
		expect.equal(result.unlocked, nil)
	end)
	t.test("a late joiner gets a share, but no win or unlock below half", function()
		local sim, data = ended("won", 3, { difficulty = "Hard" })
		local result = finish(sim, data)
		expect.equal(result.stars, 15)
		expect.equal(result.luckyTickets, 0)
		expect.equal(data.stats.wins, 0)
		expect.equal(next(data.wins), nil)
		expect.equal(data.pass.xp, 0)
		expect.equal(data.quest.progress, 0)
		expect.equal(result.unlocked, nil)
	end)
	t.test("a late joiner with at least half the run counts as a win", function()
		local sim, data = ended("won", 8)
		finish(sim, data)
		expect.equal(data.stats.wins, 1)
		expect.equal(data.wins.SunnyVillage.Normal, true)
	end)
	t.test("joining at the very end pays and records nothing but the run", function()
		local sim, data = ended("won", 0, { difficulty = "Nightmare" })
		local result = finish(sim, data, { doubleStars = true })
		expect.equal(result.stars, 0)
		expect.equal(result.luckyTickets, 0)
		expect.equal(data.stats.wins, 0)
		expect.equal(next(data.wins), nil)
	end)
	t.test("endless keeps the best wave and never counts as a map win", function()
		local sim, data = ended("lost", 34, { mode = "endless", map = "VolcanoPath" })
		local result = finish(sim, data)
		expect.equal(result.stars, 51)
		expect.equal(result.newBest, true)
		expect.equal(result.won, false)
		expect.equal(result.totalWaves, nil)
		expect.equal(data.stats.bestEndless, 34)
		expect.equal(next(data.wins), nil)
		expect.equal(finish(sim, data).newBest, false)
		sim, data = ended("lost", 10, { mode = "endless" })
		data.stats.bestEndless = 34
		expect.equal(finish(sim, data).newBest, false)
		expect.equal(data.stats.bestEndless, 34)
	end)
	t.test("a story run does not touch the endless best", function()
		local sim, data = ended("won", 20)
		finish(sim, data)
		expect.equal(data.stats.bestEndless, 0)
	end)
end
