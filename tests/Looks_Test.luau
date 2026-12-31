-- Looks of the player's own heroes: every look can be had without Robux, nobody wears what is not theirs, and a look
-- never changes the fight. Also the hits in a row.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Classes = require(Shared.config.Classes)
local Finishes = require(Shared.config.Finishes)
local Heroes = require(Shared.config.Heroes)
local Looks = require(Shared.config.Looks)
local Products = require(Shared.config.Products)
local Skins = require(Shared.config.Skins)
local Wardrobe = require(Shared.Wardrobe)
local Closet = require(Server.Closet)
local PlayerData = require(Server.PlayerData)
local Fighters = require(Server.run.Fighters)
local RunSim = require(Server.run.RunSim)

local NAN = 0 / 0

return function(t)
	local expect = t.expect
	t.test("every look has a finish, a class and exactly one way to get it, without Robux", function()
		local names = {}
		for _, id in Looks.ORDER do
			local def = Looks.defs[id]
			expect.truthy(Finishes[def.finish])
			expect.truthy(Classes.get(def.class))
			expect.truthy(table.find(Looks.SLOTS, def.slot))
			expect.truthy((def.stars ~= nil) ~= (def.goal ~= nil))
			expect.truthy(not def.stars or def.stars > 0)
			expect.truthy(not def.goal or (Wardrobe.GOALS[def.goal[1]] and def.goal[2] > 0))
			expect.equal(def.robux, nil)
			expect.falsy(names[def.name .. def.class])
			names[def.name .. def.class] = true
		end
		local count = 0
		for _ in Looks.defs do
			count += 1
		end
		expect.equal(count, #Looks.ORDER)
	end)
	t.test("at least four in ten looks are earned by playing, for every class and slot", function()
		for _, classId in { "Warrior", "Ranger" } do
			for _, slot in Looks.SLOTS do
				local earned, all = 0, 0
				for _, def in Looks.defs do
					if def.class == classId and def.slot == slot then
						all += 1
						earned += if def.goal then 1 else 0
					end
				end
				expect.truthy(all >= 10 and earned / all >= 0.4)
			end
		end
	end)
	t.test("skins for stars or goals belong to a real defender and are no Robux product", function()
		for _, id in Skins.ORDER do
			local def = Skins.defs[id]
			expect.truthy(def.kind == "crystal" or Heroes.get(def.heroId))
			if def.source == "stars" or def.source == "goal" then
				expect.equal(def.source == "goal", def.goal ~= nil)
				expect.equal(def.source == "stars", def.stars ~= nil)
				expect.equal(Products.defs["Skin_" .. id], nil)
			end
		end
	end)
	t.test("a goal unlocks a look exactly at its number", function()
		local data = PlayerData.template()
		expect.falsy(Wardrobe.owns(data, "Warrior_Flamebrand"))
		data.stats.wins = 2
		expect.falsy(Wardrobe.owns(data, "Warrior_Flamebrand"))
		expect.falsy(Closet.wear(data, "Warrior", "weapon", "Warrior_Flamebrand"))
		data.stats.wins = 3
		expect.truthy(Wardrobe.owns(data, "Warrior_Flamebrand"))
		expect.truthy(Closet.wear(data, "Warrior", "weapon", "Warrior_Flamebrand"))
		data.wins = { SunnyVillage = { Normal = true, Hard = true, Nightmare = false } }
		expect.equal((Wardrobe.progress(data, "Warrior_Dragonfang")), 2)
	end)
	t.test("a new player owns no look, and the first battle gives one per hero", function()
		local data = PlayerData.template()
		expect.equal(#Wardrobe.earned(data), 0)
		data.stats.runs = 1
		expect.equal(#Wardrobe.earned(data), 4)
	end)
	t.test("buying takes the price once", function()
		local data = PlayerData.template()
		data.stars = 450
		expect.truthy(Closet.buy(data, "Warrior_KingsOath"))
		expect.equal(data.stars, 250)
		expect.falsy(Closet.buy(data, "Warrior_KingsOath"))
		expect.falsy(Closet.buy(data, "Warrior_Starshard")) -- too expensive
		expect.equal(data.stars, 250)
		expect.truthy(Closet.buy(data, "CrystalRose"))
		expect.equal(data.stars, 0)
		expect.truthy(PlayerData.equipCrystal(data, "CrystalRose"))
	end)
	t.test("what is earned, sold for Robux or part of the pass can't be bought this way", function()
		local data = PlayerData.template()
		data.stars = 1e6
		for _, id in
			{
				"Warrior_Flamebrand",
				"BramChocolate",
				"BramGalaxy",
				"CrystalVoid",
				"CrimsonBram",
				"Nope",
				"",
				1,
				NAN,
				true,
				{},
			}
		do
			expect.falsy(Closet.buy(data, id))
		end
		expect.falsy(Closet.buy(data, nil))
		expect.equal(data.stars, 1e6)
		expect.equal(next(data.looks), nil)
		expect.equal(next(data.skins), nil)
	end)
	t.test("nobody wears what is not theirs, of another class or in another slot", function()
		local data = PlayerData.template()
		data.looks.Warrior_KingsOath, data.looks.Ranger_JadeLongbow = true, true
		for _, case in
			{
				{ "Warrior", "weapon", "Warrior_Starshard" },
				{ "Warrior", "weapon", "Ranger_JadeLongbow" },
				{ "Warrior", "armor", "Warrior_KingsOath" },
				{ "Ranger", "weapon", "Warrior_KingsOath" },
				{ "Paladin", "weapon", "Warrior_KingsOath" },
				{ "Nobody", "weapon", nil },
				{ "Warrior", "crown", nil },
				{ "Warrior", 1, "Warrior_KingsOath" },
				{ "Warrior", "weapon", 5 },
				{ "Warrior", "weapon", false },
				{ "Warrior", "weapon", {} },
				{ "Warrior", "weapon", "CrystalRuby" },
				{ {}, {}, {} },
			}
		do
			expect.falsy(Closet.wear(data, case[1], case[2], case[3]))
		end
		expect.equal(next(data.wear), nil)
		expect.truthy(Closet.wear(data, "Warrior", "weapon", "Warrior_KingsOath"))
		expect.equal(PlayerData.loadout(data).look.weapon, "Warrior_KingsOath")
		data.class = "Ranger"
		expect.equal(PlayerData.loadout(data).look.weapon, nil)
		expect.truthy(Closet.wear(data, "Warrior", "weapon", nil))
		expect.equal(data.wear.Warrior.weapon, nil)
	end)
	t.test("a broken save loses only the looks that are wrong", function()
		local data = PlayerData.template()
		data.looks.Warrior_KingsOath = true
		data.wear = {
			Warrior = { weapon = "Warrior_KingsOath", armor = "Warrior_DreadKnight", hat = "x" },
			Ranger = 5,
			Ghost = { weapon = "Warrior_KingsOath" },
		}
		PlayerData.sanitize(data)
		expect.equal(data.wear.Warrior.weapon, "Warrior_KingsOath")
		expect.equal(data.wear.Warrior.armor, nil)
		expect.equal(data.wear.Ranger, nil)
		expect.equal(data.wear.Ghost, nil)
	end)

	-- A run with one monster that never dies next to the hero. blow() hits it and returns the damage.
	local function arena(look)
		local sim = RunSim.new("SunnyVillage", "Normal", "story", function()
			return 0
		end)
		local loadout = PlayerData.loadout(PlayerData.template())
		loadout.look = look or {}
		sim:addPlayer(1, "A", loadout)
		sim:startWave()
		sim.queue = { { at = 1e9, monster = "Blobbin", path = 1 } }
		sim:_spawn({ monster = "Blobbin", path = 1, dist = 50 })
		local monster = sim.monsters[#sim.monsters]
		monster.shield, monster.armor = 0, 0
		local fighter = sim.fighters[1]
		local function blow(): number
			monster.hp, monster.maxHp = 1e9, 1e9
			fighter.x, fighter.z = monster.x + 2, monster.z
			sim.clock += fighter.class.attack.interval
			expect.truthy(Fighters.attack(sim, 1))
			return 1e9 - monster.hp
		end
		return sim, fighter, blow
	end
	t.test("a look never changes a blow", function()
		local _, _, plain = arena()
		local _, _, fancy = arena({ weapon = "Warrior_VoidReaper", armor = "Warrior_GoldenKing" })
		for _ = 1, 6 do
			expect.equal(plain(), fancy())
		end
	end)
	t.test("hits in a row make blows stronger, up to the last rank", function()
		local _, fighter, blow = arena()
		local first = blow()
		expect.truthy(first > 0)
		local last
		for _ = 1, 150 do
			last = blow()
		end
		local top = Classes.STREAKS[#Classes.STREAKS]
		expect.truthy(fighter.streak >= top.hits)
		expect.equal(fighter.force, 1) -- never left on for skills and automatic blows
		while fighter.blow ~= 1 do
			last = blow()
		end
		expect.truthy(math.abs(last / first - (1 + top.bonus)) < 0.01)
	end)
	t.test("a pause, a miss and a knock-out end the row", function()
		local sim, fighter, blow = arena()
		for _ = 1, 12 do
			blow()
		end
		expect.truthy(fighter.streak >= 12)
		sim.clock += Classes.STREAK_BREAK + 0.1
		blow()
		expect.truthy(fighter.streak < 12 and fighter.streak > 0)
		for _ = 1, 12 do
			blow()
		end
		Fighters.slam(sim, fighter.x, fighter.z, 5)
		for _ = 1, 5 do
			Fighters.slam(sim, fighter.x, fighter.z, 5)
		end
		expect.truthy(fighter.downLeft > 0)
		expect.equal(fighter.streak, 0)
	end)
end
