local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Build = require(Shared.Build)
local Wardrobe = require(Shared.Wardrobe)
local Classes = require(Shared.config.Classes)
local Items = require(Shared.config.Items)
local Finishes = require(Shared.config.Finishes)
local Talents = require(Shared.config.Talents)
local Weapons = require(Shared.models.Weapons)
local Extras = require(Shared.models.Extras)
local PlayerData = require(Server.PlayerData)
local Rewards = require(Server.Rewards)
local Training = require(Server.Training)
local RunSim = require(Server.run.RunSim)

local function xpOf(level)
	local total = 0
	for i = 1, level - 1 do
		total += Build.xpFor(i)
	end
	return total
end
local function atLevel(level, classId)
	local data = PlayerData.template()
	data.builds[classId or "Warrior"] = { xp = xpOf(level), talents = {} }
	return data
end
local function fixed(...)
	local list, at = { ... }, 0
	return function()
		at = at % #list + 1
		return list[at]
	end
end

return function(t)
	local expect = t.expect

	t.test("levels: start at 1, exact borders, and nothing above the top", function()
		expect.equal(Build.level(0), 1)
		expect.equal(Build.level(Build.xpFor(1) - 1), 1)
		expect.equal(Build.level(Build.xpFor(1)), 2)
		expect.equal(Build.level(xpOf(Talents.MAX_LEVEL)), Talents.MAX_LEVEL)
		local level, _, need = Build.level(1e9)
		expect.equal(level, Talents.MAX_LEVEL)
		expect.equal(need, nil)
	end)
	t.test("every talent and item is complete and small enough", function()
		for _, classId in Classes.ORDER do
			local tree = Talents.trees[classId]
			expect.equal(#tree, 3)
			local seen, points = {}, 0
			for _, branch in tree do
				expect.equal(#branch.talents, #Talents.NEED)
				local before = 0
				for row, talent in branch.talents do
					expect.falsy(seen[talent.id], talent.id)
					seen[talent.id] = true
					expect.truthy(before >= Talents.NEED[row], talent.id .. " can be reached")
					before += talent.max
					points += talent.max
				end
			end
			expect.truthy(points > Talents.MAX_LEVEL - 1, "a choice")
			local slots = {}
			for _, id in Items.ORDER do
				local def = Items.defs[id]
				if not def.class or def.class == classId then
					slots[def.slot .. def.rarity] = true
				end
			end
			for _, slot in { "weapon", "armor" } do
				for _, rarity in Items.RARITIES do
					expect.truthy(slots[slot .. rarity], classId .. slot .. rarity)
				end
			end
		end
		for _, id in Items.ORDER do
			local def = Items.defs[id]
			expect.truthy(#Build.describe(def.mod) > 0, id)
			if def.slot ~= "amulet" then
				expect.truthy(Finishes[def.finish], id)
			end
			if def.slot == "weapon" then
				expect.truthy(Weapons.shapes == nil or Weapons.shapes[def.shape], id)
			end
			for _, extra in def.extras or {} do
				expect.truthy(Extras.list[extra], id .. extra)
			end
		end
		for difficulty, chances in Items.CHANCES do
			local sum = 0
			for _, chance in chances do
				sum += chance
			end
			expect.equal(sum, 100, difficulty)
		end
	end)
	t.test("talents need a point and an open row, and can never go over", function()
		local data = atLevel(1)
		expect.falsy(Training.learn(data, "Warrior", "edge"))
		data = atLevel(5)
		expect.falsy(Training.learn(data, "Warrior", "wide"), "row two is closed")
		for _ = 1, 3 do
			expect.truthy(Training.learn(data, "Warrior", "edge"))
		end
		expect.falsy(Training.learn(data, "Warrior", "edge"), "complete")
		expect.truthy(Training.learn(data, "Warrior", "wide"))
		expect.falsy(Training.learn(data, "Warrior", "wide"), "no points left")
		expect.equal((Build.points(data, "Warrior")), 0)
		expect.truthy(Training.forget(data, "Warrior"))
		expect.equal((Build.points(data, "Warrior")), 4)
	end)
	t.test("a cheater cannot learn or wear what is not theirs", function()
		local data = atLevel(20)
		for _, bad in { "giant", "nope", 5, {}, true } do
			expect.falsy(Training.learn(data, "Warrior", bad))
		end
		for _, class in { "Monk", 5, {}, true } do
			expect.falsy(Training.learn(data, class, "edge"))
			expect.falsy(Training.forget(data, class))
			expect.falsy(Training.equip(data, class, "weapon", nil))
		end
		expect.falsy(Training.learn(data, nil, nil))
		expect.falsy(Training.equip(data, "Warrior", "weapon", "Gear_Warrior_Worldsplitter"), "not owned")
		data.items.Gear_Warrior_Worldsplitter = 1
		data.items.Gear_WolfTooth = 1
		expect.truthy(Training.equip(data, "Warrior", "weapon", "Gear_Warrior_Worldsplitter"))
		expect.falsy(Training.equip(data, "Ranger", "weapon", "Gear_Warrior_Worldsplitter"), "another class")
		expect.falsy(Training.equip(data, "Warrior", "armor", "Gear_Warrior_Worldsplitter"), "another slot")
		for _, bad in { "xp", "talents", 1, {} } do
			expect.falsy(Training.equip(data, "Warrior", bad, "Gear_WolfTooth"))
		end
		for _, bad in { 5, {}, "x" } do
			expect.falsy(Training.equip(data, "Warrior", "amulet", bad))
		end
		expect.truthy(Training.equip(data, "Warrior", "weapon", nil))
		expect.equal(Build.worn(data, "Warrior", "weapon"), nil)
	end)
	t.test("bonuses end up in the hero, and the standard class never changes", function()
		local data = atLevel(20)
		expect.equal(Build.class(data, "Warrior"), Classes.defs.Warrior)
		local power, health = Classes.defs.Warrior.attack.power, Classes.defs.Warrior.health
		for _ = 1, 3 do
			Training.learn(data, "Warrior", "edge")
			Training.learn(data, "Warrior", "plates")
		end
		data.items.Gear_Warrior_SoldiersBlade = 5
		Training.equip(data, "Warrior", "weapon", "Gear_Warrior_SoldiersBlade")
		local class = Build.class(data, "Warrior")
		expect.near(class.attack.power, power * (1 + 0.12 + 0.04 * 2), 1e-6)
		expect.equal(class.health, math.floor(health * 1.24 + 0.5))
		expect.equal(Classes.defs.Warrior.attack.power, power)
		expect.equal(Build.class(data, "Ranger"), Classes.defs.Ranger, "only this hero")
	end)
	t.test("the strongest possible hero stays within reason", function()
		for _, classId in Classes.ORDER do
			local data = atLevel(20, classId)
			for _, branch in Talents.trees[classId] do
				for _, talent in branch.talents do
					for _ = 1, talent.max do
						Training.learn(data, classId, talent.id)
					end
				end
			end
			for _, id in Items.ORDER do
				data.items[id] = Items.MAX_LEVEL
			end
			for _, slot in Items.SLOTS do
				for _, id in Items.ORDER do
					if Items.defs[id].rarity == "legendary" and Items.defs[id].slot == slot then
						Training.equip(data, classId, slot, id)
					end
				end
			end
			local base, class = Classes.defs[classId], Build.class(data, classId)
			expect.truthy(class.attack.power <= base.attack.power * 1.5, classId .. " damage")
			expect.truthy(class.health <= base.health * 1.7, classId .. " health")
			expect.truthy(class.skill.cooldown >= base.skill.cooldown * 0.65, classId .. " cooldown")
			expect.truthy((class.mods.armor or 0) <= 0.35, classId .. " armor")
		end
	end)
	t.test("a second copy makes an item better, a sixth gives stars", function()
		local data = PlayerData.template()
		local first = Training.loot(data, "Warrior", "Normal", fixed(0, 0))
		expect.truthy(first.isNew)
		expect.equal(Items.defs[first.id].rarity, "common")
		expect.equal(Build.worn(data, "Warrior", Items.defs[first.id].slot), first.id, "worn right away")
		for level = 2, Items.MAX_LEVEL do
			expect.equal(Training.loot(data, "Warrior", "Normal", fixed(0, 0)).level, level)
		end
		local stars = data.stars
		expect.equal(Training.loot(data, "Warrior", "Normal", fixed(0, 0)).stars, Items.SPARE_STARS.common)
		expect.equal(data.stars, stars + Items.SPARE_STARS.common)
		expect.equal(data.items[first.id], Items.MAX_LEVEL)
		for roll = 0, 0.999, 0.037 do
			local item = Training.loot(data, "Mage", "Nightmare", fixed(roll, 0.9999))
			local def = Items.defs[item.id]
			expect.truthy(not def.class or def.class == "Mage")
		end
		for _ = 1, 50 do
			local item = Training.loot(data, "Mage", "Normal", fixed(0.9999, 0.5))
			expect.equal(Items.defs[item.id].rarity, "epic", "no legendary on Normal")
		end
	end)
	t.test("a win gives gear and experience once, a loss only experience", function()
		local data = PlayerData.template()
		local sim = RunSim.new("SunnyVillage", "Normal", "story")
		sim:addPlayer(1, "A", PlayerData.loadout(data))
		for _ = 1, 8 do
			Rewards.waveCleared(data, 20000, sim, 1)
		end
		expect.equal(Build.xp(data, "Warrior"), 80)
		sim.phase, sim.cleared = "won", 8
		sim.players[1].wavesPresent = 8
		local result = Rewards.finish(data, {}, sim, 1, 20000, fixed(0, 0))
		expect.equal(#result.loot, 1)
		expect.equal(result.hero.classId, "Warrior")
		expect.equal(Build.xp(data, "Warrior"), 130)
		expect.equal(#Rewards.finish(data, {}, sim, 1, 20000, fixed(0, 0)).loot, 0, "never twice")
		local other = PlayerData.template()
		local lost = RunSim.new("SunnyVillage", "Normal", "story")
		lost:addPlayer(1, "A", PlayerData.loadout(other))
		lost.phase, lost.cleared = "lost", 3
		lost.players[1].wavesPresent = 3
		expect.equal(#Rewards.finish(other, {}, lost, 1, 20000).loot, 0)
	end)
	t.test("somebody who joined for the last wave gets no gear", function()
		local data = PlayerData.template()
		local sim = RunSim.new("SunnyVillage", "Normal", "story")
		sim:addPlayer(1, "A", PlayerData.loadout(data))
		sim.phase, sim.cleared = "won", 8
		sim.players[1].wavesPresent = 1
		expect.equal(#Rewards.finish(data, {}, sim, 1, 20000).loot, 0)
	end)
	t.test("a broken save is repaired without taking experience", function()
		local data = PlayerData.template()
		data.items = { Gear_WolfTooth = 99, Nope = 3, Gear_StoneHeart = "x", Gear_HealingLeaf = 0 }
		data.builds = {
			Warrior = {
				xp = xpOf(4),
				talents = { edge = 3, rage = 1, nope = 2 },
				weapon = "Nope",
				amulet = "Gear_WolfTooth",
			},
			Monk = { xp = 5 },
			Ranger = "x",
			Mage = { xp = 0 / 0, talents = { edge = 3 } },
		}
		PlayerData.sanitize(data)
		expect.deepEqual(data.items, { Gear_WolfTooth = Items.MAX_LEVEL })
		expect.equal(data.builds.Monk, nil)
		expect.equal(data.builds.Ranger, nil)
		expect.equal(data.builds.Warrior.xp, xpOf(4))
		expect.deepEqual(data.builds.Warrior.talents, {}, "choose again")
		expect.equal(data.builds.Warrior.weapon, nil)
		expect.equal(data.builds.Warrior.amulet, "Gear_WolfTooth")
		expect.equal(data.builds.Mage.xp, 0)
		expect.deepEqual(data.builds.Mage.talents, {})
		local old = PlayerData.template()
		old.builds, old.items = nil, nil
		PlayerData.sanitize(old)
		expect.deepEqual(old.items, {})
	end)
	t.test("gear shows on the hero, and a look goes over it", function()
		local data = PlayerData.template()
		data.items.Gear_Warrior_RaidersAxe = 1
		Training.equip(data, "Warrior", "weapon", "Gear_Warrior_RaidersAxe")
		expect.equal(Wardrobe.outfit(data, "Warrior").weapon, "Gear_Warrior_RaidersAxe")
		expect.truthy(Wardrobe.visible("Gear_Warrior_RaidersAxe"))
		data.wear.Warrior = { weapon = "Warrior_Flamebrand" }
		expect.equal(Wardrobe.outfit(data, "Warrior").weapon, "Warrior_Flamebrand")
		expect.equal(PlayerData.loadout(data).hero.attack.radius > Classes.defs.Warrior.attack.radius, true)
	end)
end
