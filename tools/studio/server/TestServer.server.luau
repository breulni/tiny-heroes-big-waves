-- Studio multiplayer test, server half: drives real clients through co-op scenarios and checks the server state.
-- Started by StudioTestService:ExecuteMultiplayerTestAsync(n, "coop" | "duo" | "stress"); does nothing in a normal playtest.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")
local ok, args = pcall(function()
	return StudioTestService:GetTestArgs()
end)
if not ok or not table.find({ "coop", "duo", "stress" }, args) then
	return
end

local channel = Instance.new("RemoteFunction")
channel.Name = "TestChannel"
channel.Parent = ReplicatedStorage
local RunHost = require(ServerScriptService.Server.run.RunHost)
local Profiles = require(ServerScriptService.Server.Profiles)
local HeroStats = require(ReplicatedStorage.Shared.HeroStats)

local lines, failures, serverErrors = {}, 0, {}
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
	return channel:InvokeClient(player, "request", action, payload)
end
local function report(player)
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
	-- BECOME: walking around as a hero, over the real remotes
	check("b can't become a's hero", not request(b, "possess", { towerId = towerA }))
	check("a becomes a hero", request(a, "possess", { towerId = towerA }))
	check("b becomes a hero", request(b, "possess", { towerId = towerB }))
	local walker = run.sim.towers[towerA]
	local fromX = walker.x
	for _ = 1, 10 do
		channel:InvokeClient(a, "steer", 1, 0)
		task.wait(0.05)
	end
	check("a's hero walks", math.abs(walker.x - fromX) > 4, walker.x - fromX)
	channel:InvokeClient(a, "steer", 1000, 0)
	local at, since = walker.x, os.clock()
	task.wait(0.3)
	local pace = math.abs(walker.x - at) / (os.clock() - since)
	check("no speed cheating", pace < 40, pace)
	channel:InvokeClient(a, "steer", 0 / 0, "x")
	check("strike", request(a, "strike"))
	check("no double strike", not request(a, "strike"))
	check("others see the walking hero", report(b).drivenSeen >= 1, report(b).drivenSeen)
	check("a lets go", request(a, "release"))
	check("hero is back on its spot", walker.driver == nil and walker.x == run.sim.map.slots[walker.slot][1])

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
			{ "possess", { towerId = 0 / 0 } },
			{ "strike", {} },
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
	local fair = 30 * run.sim.totalWaves / 15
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

-- Two clients: fighting as a hero, changing hero and hunters that walk by themselves. Needs less memory than "coop".
local function duo()
	check("two clients loaded", ready(2))
	task.wait(3)
	local list = Players:GetPlayers()
	local a, b = list[1], list[2]
	local choice = { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story", privacy = "open" }
	check("create party", request(a, "createParty", choice))
	check("b joins", request(b, "joinParty", { partyId = 1 }))
	check("leader starts", request(a, "startParty"))
	local sim = RunHost.of(a.UserId).sim
	sim.coins = 2000
	local _, hunterId = request(a, "place", { heroId = "BlacksmithBerta", slot = 5 })
	local _, bramId = request(a, "place", { heroId = "BakerBram", slot = 3 })
	local _, finnId = request(b, "place", { heroId = "FisherFinn", slot = 9 })
	local hunter, bram = sim.towers[hunterId], sim.towers[bramId]
	check("a hero that stands still is not sent", report(b).drivenSeen <= 1, report(b).drivenSeen)
	check("start", request(a, "startWave"))
	local x, z = hunter.x, hunter.z
	check(
		"the hunter leaves its spot",
		waitUntil(15, function()
			return math.abs(hunter.x - x) + math.abs(hunter.z - z) > 5
		end)
	)
	check("bram does not", bram.x == bram.homeX)
	check("b can't take a's hunter", not request(b, "possess", { towerId = hunterId }))
	check("a fights as the hunter", request(a, "possess", { towerId = hunterId }))
	check("b fights too", request(b, "possess", { towerId = finnId }))
	check("strike", request(a, "strike"))
	check("change to bram", request(a, "possess", { towerId = bramId }))
	check("the hunter is free again", hunter.driver == nil and bram.driver == a.UserId)
	check("no new strike by changing hero", not request(a, "strike"))
	check("b sees two walking heroes or more", report(b).drivenSeen >= 2, report(b).drivenSeen)
	check("the fight is counted", Profiles.get(a).stats.fights == 2, Profiles.get(a).stats.fights)
	check("back to the hunter", request(a, "possess", { towerId = hunterId }))
	for _ = 1, 8 do
		channel:InvokeClient(a, "steer", 1, 0.5)
		task.wait(0.05)
	end
	check("a lets go", request(a, "release"))
	check("the hunter lives where it was left", hunter.homeX ~= x and math.abs(hunter.x - hunter.homeX) < 12)
	request(a, "possess", { towerId = hunterId })
	check("a leaves while fighting", request(a, "leaveRun"))
	check("the hunter goes on alone", hunter.driver == nil and sim.towers[hunterId] == hunter)
	check("b takes over the hunter", request(b, "possess", { towerId = hunterId }))
	task.wait(3)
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
				if random:NextNumber() < 0.04 then
					local mine = next(sim.towers)
					if mine then
						task.spawn(request, player, "possess", { towerId = mine })
					end
				elseif random:NextNumber() < 0.02 then
					task.spawn(request, player, "release")
				else
					task.spawn(request, player, "strike")
				end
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

task.spawn(function()
	local finished, err =
		xpcall(if args == "stress" then stress elseif args == "duo" then duo else scenarios, debug.traceback)
	if not finished then
		check("scenario crashed", false, err)
	end
	table.insert(lines, 1, string.format("%d checks, %d failed", #lines, failures))
	StudioTestService:EndTest(table.concat(lines, "\n"))
end)
