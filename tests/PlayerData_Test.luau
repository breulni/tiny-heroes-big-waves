local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local PlayerData = require(Server.PlayerData)
local Classes = require(Shared.config.Classes)
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Traits = require(Shared.config.Traits)
local BattlePass = require(Shared.config.BattlePass)
local Rewards = require(Server.Rewards)
local RunSim = require(Server.run.RunSim)

local STARTERS = Heroes.STARTERS

local function seeded(seed)
	local state = seed
	return function()
		state = state * 48271 % 2147483647
		return (state - 1) / 2147483646
	end
end
local function player(extra, stars)
	local data = PlayerData.template()
	data.stars = stars or data.stars
	for _, id in extra or {} do
		data.heroes[id] = { copies = 0, champion = false }
	end
	return data
end

-- Saves as they are in the store: the very first version, and one from just before the settings existed.
local function oldSaves()
	local pass =
		{ season = BattlePass.SEASON, xp = 340, premium = false, claimedFree = {}, claimedPremium = {} }
	return {
		first = {
			version = 1,
			stars = 210,
			luckyTickets = 1,
			rerollTokens = 0,
			pity = 4,
			summons = 9,
			heroes = {
				BakerBram = { copies = 2, champion = true },
				FisherFinn = { copies = 1, champion = false },
				BeeKeeperBea = { copies = 0, champion = false },
				BlacksmithBerta = { copies = 3, champion = true },
				PiratePip = { copies = 0, champion = false, trait = "Strong" },
			},
			team = { "BakerBram", "PiratePip", "FisherFinn" },
			extraTeamSlot = false,
			wins = { SunnyVillage = { Normal = true, Hard = true } },
			daily = { lastDay = 20452, streak = 2 },
			quest = { day = 20452, progress = 3, claimed = false },
			pass = table.clone(pass),
			skins = { BramChocolate = true },
			crystalSkin = "",
			stats = { runs = 7, wins = 3, kills = 812, bosses = 9, bestEndless = 0, waves = 61 },
			receipts = { "a1" },
		},
		before = {
			version = 1,
			stars = 95,
			luckyTickets = 0,
			freeSummons = 0,
			rerollTokens = 1,
			pity = 12,
			summons = 20,
			heroes = {
				BakerBram = { copies = 0, champion = true },
				FisherFinn = { copies = 0, champion = true },
				BeeKeeperBea = { copies = 1, champion = false },
				BlacksmithBerta = { copies = 0, champion = false },
			},
			team = { "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta" },
			class = "Mage",
			extraTeamSlot = true,
			wins = { SunnyVillage = { Normal = true, Hard = true }, FrozenHarbor = { Normal = true } },
			daily = { lastDay = 20453, streak = 3 },
			quest = { day = 20453, progress = 0, claimed = true },
			pass = table.clone(pass),
			skins = {},
			crystalSkin = "",
			looks = {},
			wear = {},
			builds = { Mage = { xp = 420, talents = { edge = 2 } } },
			items = {},
			stats = {
				runs = 21,
				wins = 12,
				kills = 2210,
				bosses = 31,
				bestEndless = 17,
				waves = 190,
				fights = 19,
			},
			receipts = {},
		},
	}
end
-- What ProfileStore does before anything else touches a save.
local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = if type(value) == "table" then reconcile({}, value) else value
		elseif type(data[key]) == "table" and type(value) == "table" then
			reconcile(data[key], value)
		end
	end
	return data
end

return function(t)
	local expect = t.expect

	t.test("an old save still loads, gets its settings, and plays a whole Hard run", function()
		for name, save in oldSaves() do
			local data = PlayerData.sanitize(reconcile(save, PlayerData.template()))
			expect.deepEqual(data.settings, { shake = true, flash = true, hitstop = true })
			local stars = data.stars
			local sim = RunSim.new("SunnyVillage", "Hard", "story")
			expect.truthy(sim:addPlayer(1, name, PlayerData.loadout(data)))
			expect.truthy(sim:place(1, data.team[1], 1))
			sim:startWave()
			for _ = 1, 300 do
				sim:attack(1)
				sim:skill(1)
				sim:step(0.1)
			end
			expect.truthy(sim.players[1].bond >= 0)
			sim.phase = "won"
			sim.players[1].wavesPresent = 8
			local result = Rewards.finish(data, {}, sim, 1, 20454)
			expect.equal(result.firstWin, false, "won long ago")
			expect.truthy(data.stars > stars)
		end
	end)
	t.test("sanitize gives a save without settings all of them on, and repairs nonsense", function()
		for _, bad in { "none", 5, { "x" }, { shake = 1, flash = "no", extra = true }, {} } do
			local data = PlayerData.template()
			data.settings = bad
			expect.deepEqual(
				PlayerData.sanitize(data).settings,
				{ shake = true, flash = true, hitstop = true }
			)
		end
		local data = PlayerData.template()
		data.settings = nil
		expect.deepEqual(PlayerData.sanitize(data).settings, { shake = true, flash = true, hitstop = true })
		data.settings.shake = false
		expect.deepEqual(PlayerData.sanitize(data).settings, { shake = false, flash = true, hitstop = true })
	end)
	t.test("a setting only takes a name that exists and a real yes or no", function()
		local data, other = PlayerData.template(), PlayerData.template()
		expect.truthy(PlayerData.setSetting(data, "flash", false))
		expect.equal(data.settings.flash, false)
		expect.equal(other.settings.flash, true)
		for _, case in
			{
				{ "flash", 1 },
				{ "flash", "true" },
				{ "flash", {} },
				{ "Flash", true },
				{ "stars", true },
				{ "__index", true },
				{ 1, true },
				{ {}, true },
				{ true, true },
				{ 0 / 0, true },
			}
		do
			expect.falsy(PlayerData.setSetting(data, case[1], case[2]))
		end
		expect.falsy(PlayerData.setSetting(data, nil, true))
		expect.falsy(PlayerData.setSetting(data, "flash", nil))
		expect.deepEqual(data.settings, { shake = true, flash = false, hitstop = true })
	end)

	t.test("a new player has four starters, one summon worth of stars and one champion", function()
		local data = PlayerData.template()
		expect.equal(data.stars, Rarities.SUMMON_COST)
		expect.deepEqual(data.team, STARTERS)
		for i, id in STARTERS do
			expect.equal(data.heroes[id].champion, i == 1)
		end
		expect.equal(data.heroes.PiratePip, nil)
		data.team[1] = "x"
		data.heroes[STARTERS[2]].copies = 9
		local other = PlayerData.template()
		expect.equal(other.team[1], STARTERS[1])
		expect.equal(other.heroes[STARTERS[2]].copies, 0)
		expect.equal(STARTERS[1], "BakerBram")
	end)
	t.test("team size is 5, or 6 with the extra slot", function()
		local data = player()
		expect.equal(PlayerData.teamSlots(data), 5)
		expect.equal(PlayerData.teamSlots(data, { teamSlot = false }), 5)
		expect.equal(PlayerData.teamSlots(data, { teamSlot = true }), 6)
		data.extraTeamSlot = true
		expect.equal(PlayerData.teamSlots(data), 6)
	end)
	t.test("a valid team is stored as a copy", function()
		local data = player({ "PiratePip" })
		local team = { "PiratePip", "BakerBram" }
		expect.truthy(PlayerData.setTeam(data, team))
		team[1] = "hack"
		expect.deepEqual(data.team, { "PiratePip", "BakerBram" })
		expect.truthy(PlayerData.setTeam(data, { "BakerBram" }))
	end)
	t.test("the sixth team member needs the slot", function()
		local data = player({ "PiratePip", "GardenerGwen" })
		local six =
			{ "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta", "PiratePip", "GardenerGwen" }
		expect.falsy(PlayerData.setTeam(data, six))
		expect.truthy(PlayerData.setTeam(data, six, { teamSlot = true }))
		data.extraTeamSlot = true
		expect.truthy(PlayerData.setTeam(data, six))
		data.heroes.WizardWisp = { copies = 0, champion = false }
		local seven = table.clone(six)
		table.insert(seven, "WizardWisp")
		expect.falsy(PlayerData.setTeam(data, seven))
	end)
	t.test("bad teams are refused and the old team stays", function()
		local data = player()
		local before = table.clone(data.team)
		local bad = {
			{},
			{ "BakerBram", "BakerBram" },
			{ "PiratePip" },
			{ "BakerBram", "Nobody" },
			{ 1 },
			{ true },
			{ {} },
			{ [2] = "BakerBram" },
			{ [1] = "BakerBram", [3] = "FisherFinn" },
			{ "BakerBram", nil, "FisherFinn" },
			{ a = "BakerBram" },
			{ "BakerBram", a = "FisherFinn" },
			{ [0] = "BakerBram" },
			{ [1.5] = "BakerBram" },
			{ "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta", "BakerBram", "FisherFinn" },
		}
		for _, team in bad do
			expect.falsy(PlayerData.setTeam(data, team))
			expect.deepEqual(data.team, before)
		end
		for _, team in { "BakerBram", 5, true } do
			expect.falsy(PlayerData.setTeam(data, team))
		end
		expect.falsy(PlayerData.setTeam(data, nil))
		expect.deepEqual(data.team, before)
	end)
	t.test("champion unlock takes copies and stars exactly once", function()
		for _, id in { "FisherFinn", "PiratePip", "WizardWisp", "DragonPupDodo" } do
			local price = Rarities.defs[Heroes.defs[id].rarity]
			local data = player({ id }, price.stars)
			data.heroes[id].copies = price.copies - 1
			expect.falsy(PlayerData.unlockChampion(data, id))
			data.heroes[id].copies = price.copies
			data.stars = price.stars - 1
			expect.falsy(PlayerData.unlockChampion(data, id))
			expect.equal(data.heroes[id].copies, price.copies)
			expect.equal(data.stars, price.stars - 1)
			data.stars = price.stars
			expect.truthy(PlayerData.unlockChampion(data, id))
			expect.equal(data.stars, 0)
			expect.equal(data.heroes[id].copies, 0)
			expect.equal(data.heroes[id].champion, true)
			data.stars, data.heroes[id].copies = 1000, 5
			expect.falsy(PlayerData.unlockChampion(data, id))
			expect.equal(data.stars, 1000)
		end
	end)
	t.test("champion unlock refuses unowned and unknown heroes", function()
		local data = player(nil, 1000)
		for _, bad in { "PiratePip", "Nobody", 1, true, {} } do
			expect.falsy(PlayerData.unlockChampion(data, bad))
		end
		expect.falsy(PlayerData.unlockChampion(data, nil))
		expect.equal(data.stars, 1000)
	end)
	t.test("a reroll uses a token first, then 25 stars, else nothing", function()
		local data = player(nil, 30)
		data.rerollTokens = 1
		local ok, result = PlayerData.rerollTrait(data, "BakerBram", seeded(3))
		expect.truthy(ok)
		expect.truthy(Traits.defs[result.trait])
		expect.equal(data.heroes.BakerBram.trait, result.trait)
		expect.equal(data.rerollTokens, 0)
		expect.equal(data.stars, 30)
		expect.truthy(PlayerData.rerollTrait(data, "BakerBram", seeded(4)))
		expect.equal(data.stars, 5)
		local trait = data.heroes.BakerBram.trait
		expect.falsy(PlayerData.rerollTrait(data, "BakerBram", seeded(5)))
		expect.equal(data.stars, 5)
		expect.equal(data.heroes.BakerBram.trait, trait)
	end)
	t.test("a reroll of an unowned hero costs nothing and the rng edges stay in range", function()
		local data = player(nil, 1000)
		data.rerollTokens = 2
		for _, bad in { "PiratePip", "Nobody", 1, {} } do
			expect.falsy(PlayerData.rerollTrait(data, bad, seeded(1)))
		end
		expect.equal(data.rerollTokens, 2)
		expect.equal(data.stars, 1000)
		local _, first = PlayerData.rerollTrait(data, "BakerBram", function()
			return 0
		end)
		local _, last = PlayerData.rerollTrait(data, "BakerBram", function()
			return 0.999999999
		end)
		expect.equal(first.trait, Traits.ORDER[1])
		expect.equal(last.trait, Traits.ORDER[#Traits.ORDER])
	end)
	t.test("stars never go negative through any spending path", function()
		local data = player({ "PiratePip" }, 137)
		data.heroes.PiratePip.copies = 2
		local rng = seeded(8)
		for _ = 1, 40 do
			PlayerData.rerollTrait(data, "PiratePip", rng)
			PlayerData.unlockChampion(data, "PiratePip")
			expect.truthy(data.stars >= 0 and data.rerollTokens >= 0)
		end
	end)
	t.test("only an owned skin of that hero can be worn", function()
		local data = player()
		data.skins.BramChocolate, data.skins.CrystalRuby = true, true
		expect.truthy(PlayerData.equipSkin(data, "BakerBram", "BramChocolate"))
		for _, case in
			{
				{ "BakerBram", "BramGalaxy" }, -- not owned
				{ "FisherFinn", "BramChocolate" }, -- other hero
				{ "BakerBram", "CrystalRuby" }, -- crystal
				{ "BakerBram", "Nope" },
				{ "BakerBram", 1 },
				{ "BakerBram", {} },
				{ "BakerBram", true },
				{ "BakerBram", false },
				{ "PiratePip", "PipGhost" },
				{ "Nobody", "BramChocolate" },
				{ 5, "BramChocolate" },
			}
		do
			expect.falsy(PlayerData.equipSkin(data, case[1], case[2]))
		end
		expect.equal(data.heroes.BakerBram.skin, "BramChocolate")
		expect.equal(data.heroes.FisherFinn.skin, nil)
		expect.truthy(PlayerData.equipSkin(data, "BakerBram", nil))
		expect.equal(data.heroes.BakerBram.skin, nil)
	end)
	t.test("only an owned crystal skin goes on the crystal", function()
		local data = player()
		data.skins.BramChocolate, data.skins.CrystalRuby = true, true
		for _, bad in { "BramChocolate", "CrystalGolden", "Nope", "", 1, true, false, {} } do
			expect.falsy(PlayerData.equipCrystal(data, bad))
		end
		expect.equal(data.crystalSkin, "")
		expect.truthy(PlayerData.equipCrystal(data, "CrystalRuby"))
		expect.equal(data.crystalSkin, "CrystalRuby")
		expect.truthy(PlayerData.equipCrystal(data, nil))
		expect.equal(data.crystalSkin, "")
	end)
	t.test("a loadout is a copy of the team only", function()
		local data = player({ "PiratePip" })
		data.heroes.BakerBram.trait, data.heroes.BakerBram.skin = "Strong", "BramChocolate"
		PlayerData.setTeam(data, { "BakerBram" })
		local loadout = PlayerData.loadout(data)
		expect.deepEqual(loadout, {
			team = { "BakerBram" },
			heroes = { BakerBram = { champion = true, trait = "Strong", skin = "BramChocolate" } },
			class = "Warrior",
			look = {},
			hero = Classes.defs.Warrior,
		})
		loadout.team[2] = "PiratePip"
		loadout.heroes.BakerBram.champion = false
		expect.equal(#data.team, 1)
		expect.equal(data.heroes.BakerBram.champion, true)
	end)
	t.test("sanitize repairs the team and restores starters", function()
		local data = player()
		data.heroes.FisherFinn = nil
		data.team = { "Removed", "BakerBram", "BakerBram", "PiratePip" }
		PlayerData.sanitize(data)
		expect.truthy(data.heroes.FisherFinn)
		expect.deepEqual(data.team, { "BakerBram" })
		data.team = { "Removed" }
		PlayerData.sanitize(data)
		expect.deepEqual(data.team, STARTERS)
		data.team = table.clone(Heroes.ORDER)
		for _, id in Heroes.ORDER do
			data.heroes[id] = data.heroes[id] or { copies = 0, champion = false }
		end
		PlayerData.sanitize(data)
		expect.equal(#data.team, 6)
	end)
	t.test("sanitize keeps this season's pass and resets an old one", function()
		local data = player()
		data.pass.xp, data.pass.premium = 900, true
		PlayerData.sanitize(data)
		expect.equal(data.pass.xp, 900)
		expect.equal(data.pass.premium, true)
		data.pass.season = BattlePass.SEASON - 1
		data.pass.claimedFree["1"] = true
		PlayerData.sanitize(data)
		expect.deepEqual(
			data.pass,
			{ season = BattlePass.SEASON, xp = 0, premium = false, claimedFree = {}, claimedPremium = {} }
		)
	end)
	t.test("only an open class can be picked, and an old save gets the first", function()
		local data = PlayerData.template()
		expect.truthy(PlayerData.setClass(data, "Ranger"))
		expect.equal(PlayerData.loadout(data).class, "Ranger")
		for _, bad in { "Monk", "Nobody", 5, {} } do
			expect.falsy(PlayerData.setClass(data, bad))
		end
		expect.falsy(PlayerData.setClass(data, nil))
		data.class = nil
		expect.equal(PlayerData.sanitize(data).class, "Warrior")
	end)
end
