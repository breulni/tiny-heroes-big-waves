local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Daily = require(Server.Daily)
local PlayerData = require(Server.PlayerData)
local Config = require(Shared.config.Daily)

local TODAY = 20000

local function player()
	local data = PlayerData.template()
	data.stars = 0
	return data
end
local function dayWith(event, from)
	for day = from or TODAY, (from or TODAY) + #Config.QUESTS do
		if Daily.questFor(day).event == event then
			return day
		end
	end
	error("no quest with event " .. event)
end

return function(t)
	local expect = t.expect

	t.test("day numbers change at UTC midnight", function()
		expect.equal(Daily.dayNumber(0), 0)
		expect.equal(Daily.dayNumber(86399), 0)
		expect.equal(Daily.dayNumber(86400), 1)
	end)
	t.test("seven days in a row climb to day 7 and then start over", function()
		local data, total = player(), 0
		for i = 0, 15 do
			local day = i % 7 + 1
			local state = Daily.state(data, TODAY + i)
			expect.equal(state.day, day)
			expect.equal(state.canClaim, true)
			local ok, result = Daily.claim(data, TODAY + i)
			expect.truthy(ok)
			expect.equal(result.stars, Config.REWARDS[day])
			total += result.stars
			expect.equal(data.stars, total)
		end
	end)
	t.test("a missed day restarts the streak", function()
		local data = player()
		for i = 0, 3 do
			Daily.claim(data, TODAY + i)
		end
		expect.equal(Daily.state(data, TODAY + 5).day, 1)
		local _, result = Daily.claim(data, TODAY + 5)
		expect.equal(result.stars, 10)
	end)
	t.test("the same day cannot be claimed twice", function()
		local data = player()
		Daily.claim(data, TODAY)
		expect.equal(Daily.state(data, TODAY).canClaim, false)
		expect.equal(Daily.state(data, TODAY).day, 1)
		expect.falsy(Daily.claim(data, TODAY))
		expect.equal(data.stars, 10)
	end)
	t.test("a clock that goes backwards pays nothing and keeps the streak", function()
		local data = player()
		Daily.claim(data, TODAY)
		Daily.claim(data, TODAY + 1)
		for _, day in { TODAY, TODAY - 1, 0, -5 } do
			expect.equal(Daily.state(data, day).canClaim, false)
			expect.falsy(Daily.claim(data, day))
		end
		expect.equal(data.stars, 25)
		local _, result = Daily.claim(data, TODAY + 2)
		expect.equal(result.stars, 20)
	end)
	t.test("quest progress counts only the quest's own event and stops at the goal", function()
		local data = player()
		local day = dayWith("win")
		expect.falsy(Daily.raise(data, day, "wave"))
		expect.falsy(Daily.raise(data, day, "nonsense"))
		expect.equal(data.quest.progress, 0)
		expect.truthy(Daily.raise(data, day, "win"))
		expect.equal(data.quest.progress, 1)
		expect.truthy(Daily.raise(data, day, "win", 10))
		expect.equal(data.quest.progress, 2)
		expect.falsy(Daily.raise(data, day, "win"))
		expect.equal(data.quest.progress, 2)
	end)
	t.test("every quest can be finished and pays once", function()
		for _, quest in Config.QUESTS do
			local data = player()
			local day = dayWith(quest.event)
			for _ = 1, quest.goal - 1 do
				Daily.raise(data, day, quest.event)
			end
			expect.falsy(Daily.claimQuest(data, day))
			expect.equal(data.stars, 0)
			Daily.raise(data, day, quest.event)
			local ok, result = Daily.claimQuest(data, day)
			expect.truthy(ok)
			expect.equal(result.stars, Config.QUEST_STARS)
			expect.falsy(Daily.claimQuest(data, day))
			expect.equal(data.stars, Config.QUEST_STARS)
		end
	end)
	t.test("a new day resets progress and claim", function()
		local data = player()
		local day = dayWith("win")
		Daily.raise(data, day, "win", 2)
		Daily.claimQuest(data, day)
		Daily.refreshQuest(data, day + 1)
		expect.equal(data.quest.day, day + 1)
		expect.equal(data.quest.progress, 0)
		expect.equal(data.quest.claimed, false)
		expect.falsy(Daily.claimQuest(data, day + 1))
	end)
	t.test("yesterday's finished quest cannot be claimed today", function()
		local data = player()
		local day = dayWith("win")
		Daily.raise(data, day, "win", 2)
		expect.falsy(Daily.claimQuest(data, day + 1))
		expect.equal(data.stars, 0)
	end)
	t.test("a clock that goes backwards does not reopen a claimed quest", function()
		local data = player()
		local day = dayWith("win")
		Daily.raise(data, day, "win", 2)
		Daily.claimQuest(data, day)
		expect.falsy(Daily.claimQuest(data, day - 1))
		expect.equal(data.quest.claimed, true)
		expect.equal(data.quest.day, day)
		expect.equal(data.stars, Config.QUEST_STARS)
	end)
end
