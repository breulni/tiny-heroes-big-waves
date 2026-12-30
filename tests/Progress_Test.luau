local Shared = game:GetService("ReplicatedStorage").Shared
local Progress = require(Shared.Progress)
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)

return function(t)
	local expect = t.expect

	local function openList(wins)
		local list = {}
		for _, mapId in Maps.ORDER do
			for _, difficultyId in Difficulties.ORDER do
				if Progress.isUnlocked(wins, mapId, difficultyId) then
					table.insert(list, `{mapId}/{difficultyId}`)
				end
			end
		end
		return list
	end

	t.test("a new player only has Duskfall Village Normal", function()
		expect.deepEqual(openList({}), { "SunnyVillage/Normal" })
		expect.deepEqual(openList(nil), { "SunnyVillage/Normal" })
		expect.falsy(Progress.isEndlessUnlocked({}))
	end)

	t.test("mercy grows with defeats and ends at the first win", function()
		local function mercy(runs, wins, mapId, difficultyId, mode)
			local stats = { runs = runs, wins = wins }
			return Progress.mercy(stats, mapId or "SunnyVillage", difficultyId or "Normal", mode or "story")
		end
		expect.equal(mercy(0, 0), 1)
		expect.truthy(mercy(2, 0) < mercy(1, 0) and mercy(1, 0) < 1)
		expect.equal(mercy(50, 0), mercy(3, 0))
		expect.truthy(mercy(50, 0) > 0.5)
		expect.equal(mercy(5, 1), 1)
		expect.equal(mercy(5, 0, "FrozenHarbor"), 1)
		expect.equal(mercy(5, 0, nil, "Hard"), 1)
		expect.equal(mercy(5, 0, nil, nil, "endless"), 1)
	end)

	t.test("maps open one by one on Normal", function()
		local wins = { SunnyVillage = { Normal = true } }
		expect.truthy(Progress.isUnlocked(wins, "FrozenHarbor", "Normal"))
		expect.falsy(Progress.isUnlocked(wins, "VolcanoPath", "Normal"))
		wins.FrozenHarbor = { Normal = true }
		expect.truthy(Progress.isUnlocked(wins, "VolcanoPath", "Normal"))
	end)

	t.test("difficulties open in order, per map", function()
		local wins = { SunnyVillage = { Normal = true } }
		expect.truthy(Progress.isUnlocked(wins, "SunnyVillage", "Hard"))
		expect.falsy(Progress.isUnlocked(wins, "SunnyVillage", "Nightmare"))
		expect.falsy(Progress.isUnlocked(wins, "FrozenHarbor", "Hard"))
		wins.SunnyVillage.Hard = true
		expect.truthy(Progress.isUnlocked(wins, "SunnyVillage", "Nightmare"))
	end)

	t.test("endless opens after Dragonfire Pass on any difficulty, not after other maps", function()
		expect.falsy(
			Progress.isEndlessUnlocked({ FrozenHarbor = { Normal = true, Hard = true, Nightmare = true } })
		)
		for _, difficultyId in Difficulties.ORDER do
			expect.truthy(Progress.isEndlessUnlocked({ VolcanoPath = { [difficultyId] = true } }))
		end
	end)

	t.test("unknown ids and wrong types are locked", function()
		local all = {}
		for _, mapId in Maps.ORDER do
			all[mapId] = { Normal = true, Hard = true, Nightmare = true }
		end
		for _, pair in
			{
				{ "Moon", "Normal" },
				{ "SunnyVillage", "Easy" },
				{ 1, "Normal" },
				{ "SunnyVillage", 2 },
				{ {}, {} },
			}
		do
			expect.equal(Progress.isUnlocked(all, pair[1], pair[2]), false)
		end
		expect.equal(Progress.isUnlocked(all, nil, "Normal"), false)
		expect.equal(Progress.isUnlocked(all, "SunnyVillage", nil), false)
		for _, junk in { "wins", 7, true } do
			expect.equal(Progress.isUnlocked(junk, "FrozenHarbor", "Normal"), false)
			expect.equal(Progress.isEndlessUnlocked(junk), false)
		end
		expect.equal(Progress.isUnlocked({ SunnyVillage = true }, "FrozenHarbor", "Normal"), false)
		expect.equal(
			Progress.isUnlocked({ SunnyVillage = { Normal = "yes" } }, "FrozenHarbor", "Normal"),
			false
		)
		expect.equal(Progress.isEndlessUnlocked({ VolcanoPath = 1 }), false)
		expect.equal(Progress.isEndlessUnlocked(nil), false)
	end)

	t.test("requirement says what to win, only while locked", function()
		expect.equal(Progress.requirement({}, "FrozenHarbor", "Normal"), "Win Duskfall Village on Normal")
		expect.equal(Progress.requirement({}, "SunnyVillage", "Nightmare"), "Win Duskfall Village on Hard")
		expect.equal(Progress.requirement({}, "SunnyVillage", "Normal"), nil)
		expect.equal(
			Progress.requirement({ SunnyVillage = { Normal = true } }, "FrozenHarbor", "Normal"),
			nil
		)
		expect.equal(Progress.requirement({}, "Moon", "Normal"), nil)
		expect.equal(Progress.endlessRequirement(), "Win Dragonfire Pass on Normal")
	end)

	t.test("furthest map follows the wins", function()
		expect.equal(Progress.furthestMap(nil), "SunnyVillage")
		expect.equal(Progress.furthestMap({ SunnyVillage = { Normal = true } }), "FrozenHarbor")
		expect.equal(
			Progress.furthestMap({ SunnyVillage = { Normal = true }, FrozenHarbor = { Normal = true } }),
			"VolcanoPath"
		)
	end)

	t.test("newly unlocked lists readable names once", function()
		local first = { SunnyVillage = { Normal = true } }
		expect.deepEqual(Progress.newlyUnlocked({}, first), { "Duskfall Village Hard", "Frostbreak Harbor" })
		expect.deepEqual(Progress.newlyUnlocked(first, first), {})
		expect.deepEqual(Progress.newlyUnlocked(nil, nil), {})
		expect.deepEqual(
			Progress.newlyUnlocked({}, { VolcanoPath = { Normal = true } }),
			{ "Dragonfire Pass Hard", "The Shattered Crown", "Endless" }
		)
	end)
end
