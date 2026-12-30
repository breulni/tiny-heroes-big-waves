-- Studio multiplayer test, server half: drives real clients through co-op scenarios and checks the server state.
-- Started by StudioTestService:ExecuteMultiplayerTestAsync(3, "coop"); does nothing in a normal playtest.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")
local ok, args = pcall(function() return StudioTestService:GetTestArgs() end)
if not ok or args ~= "coop" then return end

local channel = Instance.new("RemoteFunction")
channel.Name = "TestChannel"
channel.Parent = ReplicatedStorage
local RunHost = require(ServerScriptService.Server.run.RunHost)
local Profiles = require(ServerScriptService.Server.Profiles)
local HeroStats = require(ReplicatedStorage.Shared.HeroStats)

local lines, failures, serverErrors = {}, 0, {}
game:GetService("LogService").MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageError then table.insert(serverErrors, message) end
end)
local function check(name, condition, detail)
	if not condition then failures += 1 end
	table.insert(lines, (if condition then "ok    " else "FAIL  ") .. name .. (if detail ~= nil then "  [" .. tostring(detail) .. "]" else ""))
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
		if condition() then return true end
		task.wait(0.1)
	end
	return condition()
end
local function ready(count)
	return waitUntil(40, function()
		local loaded = 0
		for _, player in Players:GetPlayers() do
			if Profiles.get(player) then loaded += 1 end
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
	check("nightmare is locked for a new player", not request(a, "createParty", { mapId = "SunnyVillage", difficultyId = "Nightmare", mode = "story" }))
	check("create party", request(a, "createParty", { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story", privacy = "open" }))
	check("no second party", not request(a, "createParty", { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story" }))
	local party = 1
	check("b joins", request(b, "joinParty", { partyId = party }))
	check("b can't start", not request(b, "startParty"))
	check("leader starts", request(a, "startParty"))
	local run = RunHost.of(a.UserId)
	check("both in the same run", run ~= nil and RunHost.of(b.UserId) == run)
	check("start coins for two", run.sim.coins == 350 + 227, run.sim.coins)

	-- Shared coins and ownership
	local before = run.sim.coins
	local okA, towerA = request(a, "place", { heroId = "FisherFinn", slot = 9 })
	local okB, towerB = request(b, "place", { heroId = "BakerBram", slot = 10 })
	check("both place", okA and okB)
	check("coins are shared", run.sim.coins == before - HeroStats.placeCost("FisherFinn") - HeroStats.placeCost("BakerBram"), run.sim.coins)
	check("same slot refused", not request(b, "place", { heroId = "FisherFinn", slot = 9 }))
	check("b can't sell a's hero", not request(b, "sell", { towerId = towerA }))
	check("b can't start the wave", not request(b, "startWave"))
	-- Two clients spending the same coins at the same moment
	run.sim.coins = 100
	local results = {}
	for index, player in { a, b } do
		task.spawn(function() results[index] = request(player, "place", { heroId = "FisherFinn", slot = 20 + index }) end)
	end
	waitUntil(5, function() return results[1] ~= nil and results[2] ~= nil end)
	check("simultaneous spending pays once", (results[1] == true) ~= (results[2] == true) and run.sim.coins == 0, run.sim.coins)

	-- Cheating payloads over the real remote
	local coins, lives = run.sim.coins, run.sim.lives
	for _, bad in {
		{ "place", { heroId = "BakerBram", slot = 0 / 0 } }, { "place", { heroId = "BakerBram", slot = -1 } }, { "place", { heroId = {}, slot = {} } },
		{ "place", { heroId = "DragonPupDodo", slot = 5 } }, { "upgrade", { towerId = 1e300 } }, { "sell", { towerId = "1" } },
		{ "setSpeed", { speed = 1000 } }, { "setSpeed", { speed = 0 / 0 } }, { "special", {} }, { "addCoins", { amount = 1e9 } },
		{ "summon", { lucky = true } }, { "claimPass", { tier = 1.5 } }, { "claimPass", { tier = 20, premium = true } }, { "unlockChampion", { heroId = "WizardWisp" } },
		{ "buyWithStars", { itemKey = "PremiumPass" } }, { "buyWithStars", { itemKey = "Stars3" } }, { "setTeam", { team = { "DragonPupDodo" } } },
		{ "setTeam", { team = "all" } }, { "equipCrystal", { skinId = "CrystalGolden" } }, { "claimQuest", {} }, { 5, 5 }, { "joinParty", { partyId = 0 / 0 } },
	} do
		task.wait(0.09)
		local accepted = request(a, bad[1], bad[2])
		check("refused: " .. tostring(bad[1]) .. " " .. game:GetService("HttpService"):JSONEncode(if type(bad[2]) == "table" then {} else { bad[2] }), accepted == false)
	end
	check("cheats changed nothing", run.sim.coins == coins and run.sim.lives == lives)

	-- Wave, then someone joins mid wave
	check("leader starts wave", request(a, "startWave"))
	check("monsters walk", waitUntil(5, function() return #run.sim.monsters >= 2 end))
	check("c joins mid wave", request(c, "joinParty", { partyId = party }))
	task.wait(1)
	local seenByC = report(c)
	check("late joiner sees walking monsters", seenByC.inRun and seenByC.drawnMonsters >= 2, seenByC.drawnMonsters)
	check("late joiner sees the heroes", seenByC.drawnHeroes >= 3, seenByC.drawnHeroes)
	check("late joiner gets snapshots", seenByC.snapshots > 0, seenByC.snapshots)

	-- Leaves mid wave with heroes on the field: the client window really closes
	channel:InvokeClient(b, "leaveTest")
	check("b disconnected", waitUntil(15, function() return b.Parent == nil end))
	check("run goes on without b", RunHost.of(a.UserId) == run and run.sim:playerCount() == 2, run.sim:playerCount())
	check("b's hero stays", run.sim.towers[towerB] ~= nil)
	check("team can sell b's hero", request(c, "sell", { towerId = towerB }))

	-- Leader leaves, the next one takes over, old leader comes back mid run
	check("leader leaves", request(a, "leaveRun"))
	check("c leads now", run.party.leader == c.UserId)
	coins = run.sim.coins
	task.wait(0.5)
	check("a is back in the lobby", report(a).inRun == false)
	check("old leader rejoins", request(a, "joinParty", { partyId = party }))
	check("rejoin pays no coins", run.sim.coins - coins < 100, run.sim.coins - coins)
	check("new leader has the button", request(c, "setSpeed", { speed = 1.25 }) and not request(a, "setSpeed", { speed = 1 }))

	-- Finish the run fast and check that both get the same result once, then play again
	run.sim.wave = 20
	run.sim.lives = 20
	run.sim.queue, run.sim.queueIndex, run.sim.monsters = {}, 1, {}
	run.sim.phase = "wave"
	for _, player in run.sim.players do player.wavesPresent = 19 end
	local starsA = Profiles.get(a).stars
	check("run ends", waitUntil(5, function() return run.finished end))
	task.wait(0.5)
	check("won", run.sim.phase == "won", run.sim.phase)
	check("stars paid once", Profiles.get(a).stars - starsA == 30, Profiles.get(a).stars - starsA)
	check("both see the result", report(a).results == 1 and report(c).results == 1)
	check("win unlocked frozen harbor", (Profiles.get(a).wins.SunnyVillage or {}).Normal == true)
	check("play again only for the leader", not request(a, "again"))
	check("play again", request(c, "again"))
	check("fresh run", run.sim.wave == 1 and run.sim.coins == 577 and next(run.sim.towers) == nil, run.sim.coins)

	-- New player joins the server and the party while a wave is running
	request(c, "startWave")
	StudioTestService:AddPlayers(1)
	check("extra client loaded", ready(3))
	task.wait(2)
	local d
	for _, player in Players:GetPlayers() do
		if player ~= a and player ~= c then d = player end
	end
	check("new client joins running party", d and request(d, "joinParty", { partyId = party }))

	-- Everyone leaves in the same frame
	for _, player in { a, c, d } do task.spawn(request, player, "leaveRun") end
	check("empty run is cleaned up", waitUntil(5, function() return RunHost.count() == 0 end), RunHost.count())
	task.wait(0.5)
	local arenas = 0
	for _, child in workspace:GetChildren() do
		if string.find(child.Name, "Arena_") then arenas += 1 end
	end
	check("arena is gone", arenas == 0, arenas)
	-- And the server still works
	check("a new solo run starts", request(a, "createParty", { mapId = "FrozenHarbor", difficultyId = "Normal", mode = "story", solo = true }))
	check("solo gets 350", RunHost.of(a.UserId).sim.coins == 350)
	for _, player in { a, c, d } do
		local errors = report(player).errors
		check("no client errors for " .. player.Name, #errors == 0, errors[1])
	end
	check("no server errors", #serverErrors == 0, serverErrors[1])
end

task.spawn(function()
	local finished, err = xpcall(scenarios, debug.traceback)
	if not finished then check("scenario crashed", false, err) end
	table.insert(lines, 1, string.format("%d checks, %d failed", #lines, failures))
	StudioTestService:EndTest(table.concat(lines, "\n"))
end)
