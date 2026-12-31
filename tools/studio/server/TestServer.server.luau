-- Studio multiplayer test, server half: drives real clients through co-op scenarios and checks the server state.
-- Started by StudioTestService:ExecuteMultiplayerTestAsync(n, "coop" | "duo" | "heroes" | "stress"); does nothing in a normal playtest.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")
local ok, args = pcall(function()
	return StudioTestService:GetTestArgs()
end)
if not ok or not table.find({ "coop", "duo", "heroes", "stress" }, args) then
	return
end

local channel = Instance.new("RemoteFunction")
channel.Name = "TestChannel"
channel.Parent = ReplicatedStorage
local RunHost = require(ServerScriptService.Server.run.RunHost)
local Profiles = require(ServerScriptService.Server.Profiles)
local HeroStats = require(ReplicatedStorage.Shared.HeroStats)

local lines, failures, serverErrors = {}, 0, {}
local current = "loading"
game:GetService("LogService").MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageError and not string.find(message, "TexturePack") then
		table.insert(serverErrors, message)
	end
end)
local function check(name, condition, detail)
	if not condition then
		failures += 1
	end
	table.insert(
		lines,
		(if condition then "ok    " else "FAIL  ")
			.. name
			.. (if detail ~= nil then "  [" .. tostring(detail) .. "]" else "")
	)
end
local function request(player, action, payload)
	current = `{player.Name} {action}`
	return channel:InvokeClient(player, "request", action, payload)
end
local function report(player)
	current = `report of {player.Name}`
	return channel:InvokeClient(player, "report")
end
local function waitUntil(seconds, condition)
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		if condition() then
			return true
		end
		task.wait(0.1)
	end
	return condition()
end
local function ready(count)
	return waitUntil(40, function()
		local loaded = 0
		for _, player in Players:GetPlayers() do
			if Profiles.get(player) then
				loaded += 1
			end
		end
		return loaded >= count
	end)
end

local function scenarios()
	check("three clients loaded", ready(3))
	task.wait(3)
	local list = Players:GetPlayers()
	local a, b, c = list[1], list[2], list[3]

	-- Party and start
	check(
		"nightmare is locked for a new player",
		not request(a, "createParty", { mapId = "SunnyVillage", difficultyId = "Nightmare", mode = "story" })
	)
	check(
		"create party",
		request(
			a,
			"createParty",
			{ mapId = "SunnyVillage", difficultyId = "Normal", mode = "story", privacy = "open" }
		)
	)
	check(
		"no second party",
		not request(a, "createParty", { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story" })
	)
	local party = 1
	check("b joins", request(b, "joinParty", { partyId = party }))
	check("b can't start", not request(b, "startParty"))
	check("leader starts", request(a, "startParty"))
	local run = RunHost.of(a.UserId)
	check("both in the same run", run ~= nil and RunHost.of(b.UserId) == run)
	check("start coins for two", run.sim.coins == 500 + 325, run.sim.coins)

	-- Shared coins and ownership
	local before = run.sim.coins
	local okA, towerA = request(a, "place", { heroId = "FisherFinn", slot = 9 })
	local okB, towerB = request(b, "place", { heroId = "BakerBram", slot = 10 })
	check("both place", okA and okB)
	check(
		"coins are shared",
		run.sim.coins == before - HeroStats.placeCost("FisherFinn") - HeroStats.placeCost("BakerBram"),
		run.sim.coins
	)
	check("same slot refused", not request(b, "place", { heroId = "FisherFinn", slot = 9 }))
	check("b can't sell a's hero", not request(b, "sell", { towerId = towerA }))
	check("b can't start the wave", not request(b, "startWave"))
	-- The class heroes: walking with the avatar and fighting, over the real remotes
	local hero = run.sim.fighters[a.UserId]
	check("both have a hero", hero ~= nil and run.sim.fighters[b.UserId] ~= nil)
	local fromX = hero.x
	channel:InvokeClient(a, "walk", -20, 0)
	check(
		"a's hero walks along",
		waitUntil(4, function()
			return math.abs(hero.x - fromX) > 6
		end),
		hero.x - fromX
	)
	check("attack", request(a, "attack"))
	check("no double attack", not request(a, "attack"))
	check("skill", request(a, "skill"))
	check("no double skill", not request(a, "skill"))
	check(
		"b sees a attack",
		waitUntil(2, function()
			return report(b).blows >= 1
		end)
	)
	request(a, "setClass", { classId = "Ranger" })
	check("another class only counts for the next mission", run.sim.fighters[a.UserId].classId == "Warrior")

	-- Two clients spending the same coins at the same moment
	run.sim.coins = 100
	local results = {}
	for index, player in { a, b } do
		task.spawn(function()
			results[index] = request(player, "place", { heroId = "FisherFinn", slot = 20 + index })
		end)
	end
	waitUntil(5, function()
		return results[1] ~= nil and results[2] ~= nil
	end)
	check(
		"simultaneous spending pays once",
		(results[1] == true) ~= (results[2] == true) and run.sim.coins == 0,
		run.sim.coins
	)

	-- Cheating payloads over the real remote
	local coins, lives = run.sim.coins, run.sim.lives
	for _, bad in
		{
			{ "place", { heroId = "BakerBram", slot = 0 / 0 } },
			{ "place", { heroId = "BakerBram", slot = -1 } },
			{ "place", { heroId = {}, slot = {} } },
			{ "place", { heroId = "DragonPupDodo", slot = 5 } },
			{ "upgrade", { towerId = 1e300 } },
			{ "sell", { towerId = "1" } },
			{ "setSpeed", { speed = 1000 } },
			{ "setSpeed", { speed = 0 / 0 } },
			{ "special", {} },
			{ "setClass", { classId = "Monk" } },
			{ "setClass", { classId = {} } },
			{ "learnTalent", { classId = "Warrior", talentId = "rage", points = 99 } },
			{ "learnTalent", { classId = {}, talentId = {} } },
			{ "equipItem", { classId = "Warrior", slot = "weapon", itemId = "Gear_Warrior_Worldsplitter" } },
			{ "equipItem", { classId = "Warrior", slot = "xp", itemId = 1e9 } },
			{ "relic", { index = 1.5 } },
			{ "target", { towerId = 1, mode = "all" } },
			{ "overdrive", {} },
			{ "addCoins", { amount = 1e9 } },
			{ "summon", { lucky = true } },
			{ "claimPass", { tier = 1.5 } },
			{ "claimPass", { tier = 20, premium = true } },
			{ "unlockChampion", { heroId = "WizardWisp" } },
			{ "buyWithStars", { itemKey = "PremiumPass" } },
			{ "buyWithStars", { itemKey = "Stars3" } },
			{ "setTeam", { team = { "DragonPupDodo" } } },
			{ "setTeam", { team = "all" } },
			{ "equipCrystal", { skinId = "CrystalGolden" } },
			{ "claimQuest", {} },
			{ 5, 5 },
			{ "joinParty", { partyId = 0 / 0 } },
		}
	do
		task.wait(0.09)
		local accepted = request(a, bad[1], bad[2])
		check(
			"refused: "
				.. tostring(bad[1])
				.. " "
				.. game:GetService("HttpService")
					:JSONEncode(if type(bad[2]) == "table" then {} else { bad[2] }),
			accepted == false
		)
	end
	check("cheats changed nothing", run.sim.coins == coins and run.sim.lives == lives)
	-- An attack may be allowed by now, but numbers the client adds to it do nothing
	local fighter = run.sim.fighters[a.UserId]
	local before = fighter.damage
	request(a, "attack", { damage = 1e9, power = 1e9, targets = 1e9 })
	check("no second attack with a made up wait", not request(a, "attack", { wait = 0, damage = 1e9 }))
	check("no second skill with a made up wait", not request(a, "skill", { wait = 0, damage = 1e9 }))
	check("made up damage is ignored", fighter.damage - before < 1e4, fighter.damage - before)

	-- Wave, then someone joins mid wave
	check("leader starts wave", request(a, "startWave"))
	check(
		"monsters walk",
		waitUntil(5, function()
			return #run.sim.monsters >= 2
		end)
	)
	check("c joins mid wave", request(c, "joinParty", { partyId = party }))
	task.wait(1)
	local seenByC = report(c)
	check(
		"late joiner sees walking monsters",
		seenByC.inRun and seenByC.drawnMonsters >= 2,
		seenByC.drawnMonsters
	)
	check("late joiner sees the heroes", seenByC.drawnHeroes >= 3, seenByC.drawnHeroes)
	check("late joiner gets snapshots", seenByC.snapshots > 0, seenByC.snapshots)

	-- Leaves mid wave with heroes on the field: the client window really closes
	channel:InvokeClient(b, "leaveTest")
	check(
		"b disconnected",
		waitUntil(15, function()
			return b.Parent == nil
		end)
	)
	check(
		"run goes on without b",
		RunHost.of(a.UserId) == run and run.sim:playerCount() == 2,
		run.sim:playerCount()
	)
	check("b's hero stays", run.sim.towers[towerB] ~= nil)
	check("nobody is b's hero any more", run.sim.towers[towerB].driver == nil)
	check("team can sell b's hero", request(c, "sell", { towerId = towerB }))

	-- Leader leaves, the next one takes over, old leader comes back mid run
	check("leader leaves", request(a, "leaveRun"))
	check("c leads now", run.party.leader == c.UserId)
	coins = run.sim.coins
	task.wait(0.5)
	check("a is back in the lobby", report(a).inRun == false)
	check("old leader rejoins", request(a, "joinParty", { partyId = party }))
	check("rejoin pays no coins", run.sim.coins - coins < 100, run.sim.coins - coins)
	check(
		"new leader has the button",
		request(c, "setSpeed", { speed = 1.5 }) and not request(a, "setSpeed", { speed = 1 })
	)

	-- Finish the run fast and check that both get the same result once, then play again
	run.sim.wave = run.sim.totalWaves
	run.sim.lives = 20
	run.sim.queue, run.sim.queueIndex, run.sim.monsters = {}, 1, {}
	run.sim.phase = "wave"
	for _, player in run.sim.players do
		player.wavesPresent = run.sim.totalWaves - 1
	end
	local starsA = Profiles.get(a).stars
	local Balance = require(ReplicatedStorage.Shared.config.Balance)
	local fair = 30 * run.sim.totalWaves / Balance.STAR_WAVES
	check(
		"run ends",
		waitUntil(5, function()
			return run.finished
		end)
	)
	task.wait(0.5)
	check("won", run.sim.phase == "won", run.sim.phase)
	local paid = Profiles.get(a).stars - starsA
	check("stars paid once, with the co-op bonus", paid >= fair and paid <= fair * 1.4, paid)
	check("a free summon after the first run", Profiles.get(a).freeSummons == 1, Profiles.get(a).freeSummons)
	check("both see the result", report(a).results == 1 and report(c).results == 1)
	check("win unlocked frozen harbor", (Profiles.get(a).wins.SunnyVillage or {}).Normal == true)
	check("play again only for the leader", not request(a, "again"))
	check("a locked map is refused", not request(c, "again", { mapId = "VolcanoPath" }))
	check("a nonsense map is refused", not request(c, "again", { mapId = 7 }))
	check("the team goes on to the next map", request(c, "again", { mapId = "FrozenHarbor" }))
	check("next map for both", run.sim.mapId == "FrozenHarbor" and RunHost.of(a.UserId) == run, run.sim.mapId)
	local startCoins = require(ReplicatedStorage.Shared.config.Maps).defs.FrozenHarbor.startCoins
	local share = require(ReplicatedStorage.Shared.config.Balance).COOP_COIN_PER_PLAYER
	check(
		"fresh run",
		run.sim.wave == 1
			and run.sim.coins == startCoins + math.floor(startCoins * share)
			and next(run.sim.towers) == nil,
		run.sim.coins
	)

	-- New player joins the server and the party while a wave is running
	request(c, "startWave")
	StudioTestService:AddPlayers(1)
	check("extra client loaded", ready(3))
	task.wait(2)
	local d
	for _, player in Players:GetPlayers() do
		if player ~= a and player ~= c then
			d = player
		end
	end
	check("new client joins running party", d and request(d, "joinParty", { partyId = party }))

	-- Everyone leaves in the same frame
	for _, player in { a, c, d } do
		task.spawn(request, player, "leaveRun")
	end
	check(
		"empty run is cleaned up",
		waitUntil(5, function()
			return RunHost.count() == 0
		end),
		RunHost.count()
	)
	task.wait(0.5)
	local arenas = 0
	for _, child in workspace:GetChildren() do
		if string.find(child.Name, "Arena_") then
			arenas += 1
		end
	end
	check("arena is gone", arenas == 0, arenas)
	-- And the server still works
	check(
		"a new solo run starts",
		request(
			a,
			"createParty",
			{ mapId = "FrozenHarbor", difficultyId = "Normal", mode = "story", solo = true }
		)
	)
	check("solo gets the start coins", RunHost.of(a.UserId).sim.coins == startCoins)
	for _, player in { a, c, d } do
		local errors = report(player).errors
		check("no client errors for " .. player.Name, #errors == 0, errors[1])
	end
	check("no server errors", #serverErrors == 0, serverErrors[1])
end

-- Two clients: a warrior and a ranger next to each other, a cheater who teleports, being knocked out and leaving in
-- the middle of a fight. Needs less memory than "coop".
local function duo()
	check("two clients loaded", ready(2))
	task.wait(2)
	local list = Players:GetPlayers()
	local a, b = list[1], list[2]
	local choice = { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story", privacy = "open" }
	check("a is a warrior", request(a, "setClass", { classId = "Warrior" }))
	check("b is a ranger", request(b, "setClass", { classId = "Ranger" }))
	check("a hero that does not exist is refused", not request(b, "setClass", { classId = "Monk" }))
	check("no attack outside a mission", not request(a, "attack"))
	-- Looks: only what you own, shown on the avatar in the lobby and in the mission.
	local function wear(player, id)
		return request(player, "wearLook", { classId = "Warrior", slot = "weapon", id = id })
	end
	check("a look that is not earned is refused", not wear(a, "Warrior_KnightsSword"))
	check("a look without stars is refused", not request(a, "buyLook", { id = "Warrior_Starshard" }))
	Profiles.get(a).stats.runs, Profiles.get(a).stars = 1, 1000
	check("an earned look can be worn", wear(a, "Warrior_KnightsSword"))
	check("a bought look can be worn", request(a, "buyLook", { id = "Warrior_FallenCaptain" }))
	check(
		"armor on",
		request(a, "wearLook", { classId = "Warrior", slot = "armor", id = "Warrior_FallenCaptain" })
	)
	check("paid once", Profiles.get(a).stars == 500, Profiles.get(a).stars)
	check("somebody else's class is refused", not wear(b, "Ranger_HuntersBow"))
	check("create party", request(a, "createParty", choice))
	check("b joins", request(b, "joinParty", { partyId = 1 }))
	check("leader starts", request(a, "startParty"))
	local run = RunHost.of(a.UserId)
	local sim = run.sim
	local warrior, ranger = sim.fighters[a.UserId], sim.fighters[b.UserId]
	check("both classes", warrior.classId == "Warrior" and ranger.classId == "Ranger")
	check("everybody can see it", a:GetAttribute("Hero") == "Warrior" and b:GetAttribute("Hero") == "Ranger")
	check("armor on", a.Character:FindFirstChild("HeroGear") and b.Character:FindFirstChild("HeroGear"))
	local seen = channel:InvokeClient(b, "gear", a.UserId)
	check(
		"b sees the sword and the cape of a",
		seen.weapon == "Model" and seen.cape and seen.look,
		seen.weapon
	)
	check("start", request(a, "startWave"))
	check(
		"monsters come",
		waitUntil(15, function()
			return #sim.monsters >= 2
		end)
	)

	-- Walking: the hero follows the avatar, but not faster than it can walk.
	local spawnX = warrior.x
	channel:InvokeClient(a, "teleport", -60, 0)
	task.wait(0.4)
	check("no teleporting", math.abs(warrior.x - spawnX) < 45, warrior.x - spawnX)
	check(
		"it gets there by walking",
		waitUntil(8, function()
			return warrior.x < -50
		end),
		warrior.x
	)

	-- Fighting: put both next to the first monster and let them attack over the real remotes.
	local function damage(player, fighter, action)
		local monster = sim.monsters[1]
		if not monster then
			return 0
		end
		channel:InvokeClient(player, "teleport", monster.x + 3, monster.z)
		waitUntil(6, function()
			return math.abs(fighter.x - monster.x) + math.abs(fighter.z - monster.z) < 9
		end)
		local total = fighter.damage
		task.wait(0.8)
		check(player.Name .. " " .. action, request(player, action))
		task.wait(1.2)
		return fighter.damage - total
	end
	local dealt = damage(a, warrior, "attack")
	check("the warrior hurts", dealt > 0, dealt)
	dealt = damage(b, ranger, "attack")
	check("the ranger hurts", dealt > 0, dealt)
	dealt = damage(a, warrior, "skill")
	check("earthbreaker hurts", dealt > 0, dealt)
	dealt = damage(b, ranger, "skill")
	check("arrow storm hurts", dealt > 0, dealt)
	check("both see the blows", report(a).blows >= 2 and report(b).blows >= 2, report(b).blows)
	check("the fight is counted once", Profiles.get(a).stats.fights == 1, Profiles.get(a).stats.fights)

	-- What a sees of b: legs that keep running and an arm that swings.
	channel:InvokeClient(b, "walk", 40, 0)
	task.spawn(function()
		for _ = 1, 4 do
			request(b, "attack")
			task.wait(0.4)
		end
	end)
	local seen = channel:InvokeClient(a, "watch", b.UserId, 1.2)
	check("a sees b run while attacking", seen and seen.stride > 2, seen and seen.stride)
	check("a sees b swing", seen and seen.hand > 1, seen and seen.hand)

	-- Knocked out: back to the start, no attacks, and on its feet again by itself.
	warrior.hp = 0.01
	sim.monsters[1].x, sim.monsters[1].z = warrior.x, warrior.z
	channel:InvokeClient(a, "teleport", sim.monsters[1].x, sim.monsters[1].z)
	check(
		"knocked out",
		waitUntil(12, function()
			return warrior.downLeft > 0
		end),
		warrior.hp
	)
	check("no attack while down", not request(a, "attack"))
	check(
		"up again",
		waitUntil(9, function()
			return warrior.downLeft <= 0 and warrior.hp > 0
		end)
	)
	check("free to walk again", not a.Character.HumanoidRootPart.Anchored)

	check("b leaves while fighting", request(b, "leaveRun"))
	check(
		"b takes off the armor",
		b.Character:FindFirstChild("HeroGear") == nil and b:GetAttribute("Hero") == nil
	)
	check("b can't attack any more", not request(b, "attack"))
	check(
		"a fights on",
		waitUntil(3, function()
			return (request(a, "attack"))
		end)
	)
	task.wait(1)
	for _, player in { a, b } do
		local errors = report(player).errors
		check("no client errors for " .. player.Name, #errors == 0, errors[1])
	end
	check("no server errors", #serverErrors == 0, serverErrors[1])
end

-- Two clients: a paladin and a mage with talents and gear, up to a win that pays experience and an item.
local function heroes()
	local Classes = require(ReplicatedStorage.Shared.config.Classes)
	check("two clients loaded", ready(2))
	task.wait(2)
	local list = Players:GetPlayers()
	local a, b = list[1], list[2]
	local mace = "Gear_Paladin_HandofLight"
	check("a is a paladin", request(a, "setClass", { classId = "Paladin" }))
	check("b is a mage", request(b, "setClass", { classId = "Mage" }))
	check("no points, no talent", not request(a, "learnTalent", { classId = "Paladin", talentId = "guide" }))
	check(
		"gear that was not won is refused",
		not request(a, "equipItem", { classId = "Paladin", slot = "weapon", itemId = mace })
	)
	local data = Profiles.get(a)
	data.builds.Paladin = { xp = 1000, talents = {} }
	data.items[mace] = 2
	for _ = 1, 3 do
		check("learn", request(a, "learnTalent", { classId = "Paladin", talentId = "guide" }))
	end
	check("not above the top", not request(a, "learnTalent", { classId = "Paladin", talentId = "guide" }))
	check("start over", request(a, "resetTalents", { classId = "Paladin" }))
	check("learn again", request(a, "learnTalent", { classId = "Paladin", talentId = "guide" }))
	check("wear", request(a, "equipItem", { classId = "Paladin", slot = "weapon", itemId = mace }))
	task.wait(0.3)
	local gear = a.Character:FindFirstChild("HeroGear")
	local weapon = gear and gear:FindFirstChild("Weapon")
	check("everybody sees it in the lobby", weapon ~= nil and weapon:IsA("Model"))
	local choice = { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story", privacy = "open" }
	check("create party", request(a, "createParty", choice))
	check("b joins", request(b, "joinParty", { partyId = 1 }))
	check("leader starts", request(a, "startParty"))
	local run = RunHost.of(a.UserId)
	local sim = run.sim
	local paladin, mage = sim.fighters[a.UserId], sim.fighters[b.UserId]
	check("both classes", paladin.classId == "Paladin" and mage.classId == "Mage")
	check("talents and gear count", paladin.class.attack.power > Classes.defs.Paladin.attack.power)
	check(
		"no talents during the battle change it",
		paladin.class.aura.bonus > Classes.defs.Paladin.aura.bonus
	)
	sim.coins = 5000
	for slot = 1, 6 do
		request(a, "place", { heroId = "BakerBram", slot = slot })
		task.wait(0.1)
	end
	check("start", request(a, "startWave"))
	check(
		"monsters come",
		waitUntil(15, function()
			return #sim.monsters >= 2
		end)
	)
	local function hurts(player, fighter, action)
		-- strong monsters, so the towers do not take them away
		for _, monster in sim.monsters do
			monster.hp, monster.maxHp = 1e5, 1e5
		end
		local monster = sim.monsters[1]
		if not monster then
			return check(player.Name .. " " .. action, false, "no monster")
		end
		channel:InvokeClient(player, "teleport", monster.x + 3, monster.z)
		waitUntil(6, function()
			return math.abs(fighter.x - monster.x) + math.abs(fighter.z - monster.z) < 11
		end)
		local total = fighter.damage
		task.wait(0.9)
		check(player.Name .. " " .. action, request(player, action))
		task.wait(1.4)
		check(action .. " hurts", fighter.damage > total, fighter.damage - total)
	end
	hurts(a, paladin, "attack")
	hurts(b, mage, "attack")
	hurts(a, paladin, "skill")
	hurts(b, mage, "skill")
	local tower
	for _, item in sim.towers do
		tower = item
	end
	channel:InvokeClient(a, "teleport", tower.x + 5, tower.z)
	check(
		"the light reaches a defender",
		waitUntil(10, function()
			return (tower.blessed or 1) > 1
		end)
	)
	-- The rest of the battle, quickly.
	local before = {}
	for _, player in { a, b } do
		local own = Profiles.get(player)
		local items = 0
		for _, level in own.items do
			items += level
		end
		before[player] = items
	end
	workspace:SetAttribute("TestSpeed", 8)
	sim.mercy = 0.02
	local won = waitUntil(80, function()
		for _, monster in sim.monsters do
			monster.hp = math.min(monster.hp, 5)
		end
		if sim.relicChoice then
			task.spawn(request, a, "relic", { index = 1 })
			task.spawn(request, b, "relic", { index = 1 })
		end
		return run.finished
	end)
	workspace:SetAttribute("TestSpeed", 1)
	check("won", won and sim.phase == "won", `{sim.phase} {sim.wave}`)
	task.wait(1)
	for player, class in { [a] = "Paladin", [b] = "Mage" } do
		local own = Profiles.get(player)
		local items = 0
		for _, level in own.items do
			items += level
		end
		check(player.Name .. " got one item", items == before[player] + 1, items - before[player])
		check(player.Name .. " learned", own.builds[class].xp >= 100, own.builds[class].xp)
	end
	task.wait(1)
	for _, player in { a, b } do
		local errors = report(player).errors
		check("no client errors for " .. player.Name, #errors == 0, errors[1])
	end
	check("no server errors", #serverErrors == 0, serverErrors[1])
end

-- Four players with evolved heroes on Nightmare and then endless, at high speed, while people keep
-- leaving and coming back at random moments. The run must always end and never raise an error.
local function stress()
	local Heroes = require(ReplicatedStorage.Shared.config.Heroes)
	check("four clients loaded", ready(4))
	task.wait(2)
	local list = Players:GetPlayers()
	local TEAM = { "FisherFinn", "BlacksmithBerta", "PiratePip", "WizardWisp", "DragonPupDodo" }
	for _, player in list do
		local data = Profiles.get(player)
		for _, heroId in Heroes.ORDER do
			data.heroes[heroId] = { copies = 0, champion = true }
		end
		data.team = table.clone(TEAM)
		data.wins = {
			SunnyVillage = { Normal = true, Hard = true },
			FrozenHarbor = { Normal = true, Hard = true },
			VolcanoPath = { Normal = true, Hard = true },
			ShatteredCrown = { Normal = true, Hard = true },
		}
	end
	local random = Random.new(7)
	workspace:SetAttribute("TestSpeed", 14)

	local function play(label, choice, limit)
		check(label .. ": created", request(list[1], "createParty", choice))
		task.wait(0.3)
		local run
		local partyId = choice.expectId
		for i = 2, 4 do
			check(label .. ": join " .. i, request(list[i], "joinParty", { partyId = partyId }))
		end
		check(label .. ": started", request(list[1], "startParty"))
		run = RunHost.of(list[1].UserId)
		local started, leaves, joins, count = os.clock(), 0, 0, 0
		while not run.finished and os.clock() - started < limit do
			task.wait(0.12)
			local sim = run.sim
			for _, player in list do
				if RunHost.of(player.UserId) ~= run then
					if random:NextNumber() < 0.15 and request(player, "joinParty", { partyId = partyId }) then
						joins += 1
					end
					continue
				end
				if sim.relicChoice then
					task.spawn(request, player, "relic", { index = random:NextInteger(1, 3) })
				end
				task.spawn(request, player, if random:NextNumber() < 0.1 then "skill" else "attack")
				if sim.energy >= 1 then
					task.spawn(request, player, "overdrive")
				end
				if random:NextNumber() < 0.008 and sim:playerCount() > 1 then
					if request(player, "leaveRun") then
						leaves += 1
					end
					continue
				end
				local towers = 0
				local cheapest
				for _, tower in sim.towers do
					towers += 1
					if sim:canControl(player.UserId, tower) then
						if
							sim.time >= tower.specialAt
							and #sim.monsters > 2
							and random:NextNumber() < 0.5
						then
							task.spawn(request, player, "special", { towerId = tower.id })
						end
						if tower.level < 4 and (not cheapest or tower.level < cheapest.level) then
							cheapest = tower
						end
					end
				end
				if towers < math.min(6 + sim.wave, #sim.map.slots) then
					local slot = random:NextInteger(1, #sim.map.slots)
					if
						not sim.slots[slot]
						and request(player, "place", { heroId = TEAM[towers % #TEAM + 1], slot = slot })
					then
						count += 1
					end
				elseif cheapest then
					request(player, "upgrade", { towerId = cheapest.id })
				end
				if sim.phase == "prep" and run.party.leader == player.UserId and towers >= 4 then
					request(player, "startWave")
				end
			end
			for id, tower in run.sim.towers do
				if run.sim.slots[tower.slot] ~= id then
					check(label .. ": slot table intact", false, id)
				end
			end
		end
		check(
			label .. ": run ended by itself",
			run.finished == true,
			`{run.sim.phase} wave {run.sim.wave}, {leaves} leaves, {joins} rejoins, {count} heroes`
		)
		check(label .. ": coins never negative", run.sim.coins >= 0, run.sim.coins)
		task.wait(0.5)
		for _, player in list do
			if RunHost.of(player.UserId) then
				request(player, "leaveRun")
			end
		end
		check(
			label .. ": cleaned up",
			waitUntil(5, function()
				return RunHost.count() == 0
			end)
		)
		task.wait(3)
	end
	play(
		"nightmare",
		{ mapId = "SunnyVillage", difficultyId = "Nightmare", mode = "story", privacy = "open", expectId = 1 },
		100
	)
	play("endless", { mode = "endless", privacy = "open", expectId = 2 }, 150)
	for _, player in list do
		local result = report(player)
		check("no client errors for " .. player.Name, #result.errors == 0, result.errors[1])
		local data = Profiles.get(player)
		check("stars are whole and positive", data.stars >= 0 and data.stars % 1 == 0, data.stars)
	end
	check("no server errors", #serverErrors == 0, serverErrors[1])
end

-- A client that hangs never answers: then the test still ends, and tells how far it came.
local LIMIT = if args == "stress" then 400 else 240
local ended = false
local function finish()
	if ended then
		return
	end
	ended = true
	table.insert(lines, 1, string.format("%d checks, %d failed", #lines, failures))
	StudioTestService:EndTest(table.concat(lines, "\n"))
end
task.delay(LIMIT, function()
	if not ended then
		check("finished in time", false, `stuck at: {current}; server error: {serverErrors[1] or "none"}`)
		finish()
	end
end)

task.spawn(function()
	local finished, err = xpcall(
		if args == "stress"
			then stress
			elseif args == "duo" then duo
			elseif args == "heroes" then heroes
			else scenarios,
		debug.traceback
	)
	if not finished then
		check("scenario crashed", false, err)
	end
	finish()
end)
