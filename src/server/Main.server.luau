-- Wires the systems together. All rules live in the modules.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)
local Progress = require(Shared.Progress)
local Wardrobe = require(Shared.Wardrobe)
local LobbyBuilder = require(script.Parent.world.LobbyBuilder)
local Net = require(script.Parent.Net)
local Router = require(script.Parent.Router)
local Profiles = require(script.Parent.Profiles)
local PlayerData = require(script.Parent.PlayerData)
local Summon = require(script.Parent.Summon)
local Closet = require(script.Parent.Closet)
local Training = require(script.Parent.Training)
local Daily = require(script.Parent.Daily)
local PassTrack = require(script.Parent.PassTrack)
local BattlePass = require(Shared.config.BattlePass)
local Purchases = require(script.Parent.Purchases)
local Shop = require(script.Parent.Shop)
local Parties = require(script.Parent.Parties)
local Leaderboard = require(script.Parent.Leaderboard)
local Analytics = require(script.Parent.Analytics)
local RunHost = require(script.Parent.run.RunHost)
local Avatars = require(script.Parent.run.Avatars)

local parties = Parties.new()
local lobbyDirty = false
local random = Random.new()
local function rng()
	return random:NextNumber()
end

local lobby = LobbyBuilder.build()
lobby.Name = "Lobby"
lobby.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
lobby.Parent = workspace

-- Lobby state ---------------------------------------------------------------------------------

RunHost.onPartyChanged = function()
	lobbyDirty = true
end
local lobbySpawn = lobby:FindFirstChildWhichIsA("SpawnLocation", true)
RunHost.onReturnToLobby = function(player)
	lobbyDirty = true
	-- A new avatar can take seconds to load. Until then the old one stands in the lobby, so the camera has something
	-- to look at instead of the place where the map was.
	if player.Character and lobbySpawn then
		player.Character:PivotTo(lobbySpawn.CFrame + Vector3.new(0, 3, 0))
	end
	task.spawn(function()
		player:LoadCharacterAsync()
	end)
end

-- Shows the hero and the looks of a player who is not in a battle.
local function parade(player)
	local data = Profiles.get(player)
	if data and not RunHost.of(player.UserId) then
		Avatars.parade(player, data.class, Wardrobe.outfit(data, data.class))
	end
end

local function pushLobby()
	local list, endlessMap = parties:view(), Leaderboard.map()
	for _, player in Players:GetPlayers() do
		local mine = parties:of(player.UserId)
		Net.push(player, "lobby", { parties = list, myParty = mine and mine.id, endlessMap = endlessMap })
	end
end

local function leaveEverything(player, disconnected)
	RunHost.leave(player, disconnected)
	parties:leave(player.UserId)
	lobbyDirty = true
end

-- Run actions ---------------------------------------------------------------------------------

local RUN_ACTIONS = {
	"place",
	"upgrade",
	"sell",
	"special",
	"target",
	"overdrive",
	"relic",
	"attack",
	"skill",
	"startWave",
	"setSpeed",
	"again",
}
for _, name in RUN_ACTIONS do
	Router.on(name, function(player, payload)
		return RunHost.action(player, name, payload)
	end)
end
Router.on("leaveRun", function(player)
	if not RunHost.of(player.UserId) then
		return false, "You are not in a run."
	end
	leaveEverything(player)
	return true
end)

-- Party actions -------------------------------------------------------------------------------

-- Answers are remembered for a while: friendships rarely change and the lookup is rate limited by Roblox.
local friendCache = {}
local function isFriend(player: Player, leaderId: number): boolean
	local known = friendCache[player]
	if not known then
		known = {}
		friendCache[player] = known
	end
	if not known[leaderId] or os.clock() - known[leaderId].at > 60 then
		local ok, friends = pcall(player.IsFriendsWithAsync, player, leaderId)
		if not ok then
			return false
		end
		known[leaderId] = { friends = friends, at = os.clock() }
	end
	return known[leaderId].friends
end

Router.on("createParty", function(player, payload)
	local data = Profiles.get(player)
	if not data then
		return false, "Your save is still loading."
	end
	local mode = if payload.mode == "endless" then "endless" else "story"
	local mapId, difficultyId = payload.mapId, payload.difficultyId
	if mode == "endless" then
		if not Progress.isEndlessUnlocked(data.wins) then
			return false, Progress.endlessRequirement() .. " to unlock Endless."
		end
		mapId, difficultyId = Leaderboard.map(), "Normal"
	elseif not Maps.get(mapId) or type(difficultyId) ~= "string" or not Difficulties.defs[difficultyId] then
		return false, "Unknown map."
	elseif not Progress.isUnlocked(data.wins, mapId, difficultyId) then
		return false, "You have not unlocked this yet."
	end
	local party, message = parties:create(player.UserId, player.DisplayName, {
		mapId = mapId,
		difficultyId = difficultyId,
		mode = mode,
		-- Solo runs stay open to friends only, so nobody unexpected spends your coins.
		privacy = if payload.solo == true or payload.privacy == "friends" then "friends" else "open",
	})
	if not party then
		return false, message
	end
	if payload.solo == true then
		RunHost.start(party)
	end
	lobbyDirty = true
	return true
end, true)
Router.on("joinParty", function(player, payload)
	if not Profiles.get(player) then
		return false, "Your save is still loading."
	end
	local party, message = parties:join(player.UserId, player.DisplayName, payload.partyId, function(leaderId)
		return isFriend(player, leaderId)
	end)
	if not party then
		return false, message
	end
	lobbyDirty = true
	if not player.Parent then
		parties:leave(player.UserId)
		return false
	end
	if party.state == "running" then
		local ok, reason = RunHost.join(party, player)
		if not ok then
			parties:leave(player.UserId)
			return false, reason
		end
	end
	return true
end, true)
Router.on("leaveParty", function(player)
	if not parties:of(player.UserId) then
		return false, "You are not in a party."
	end
	leaveEverything(player)
	return true
end)
Router.on("startParty", function(player)
	local party = parties:of(player.UserId)
	if not party or party.state ~= "forming" then
		return false, "There is no party to start."
	end
	if party.leader ~= player.UserId then
		return false, "Only the party leader can start."
	end
	RunHost.start(party)
	return true
end, true)

-- Collection, daily and shop ------------------------------------------------------------------

-- Wraps handlers that change saved data: loads it, pushes the new profile, logs star changes.
local function withData(action, handler)
	Router.on(action, function(player, payload)
		local data, flags = Profiles.get(player)
		if not data then
			return false, "Your save is still loading."
		end
		local before = data.stars
		local ok, result = handler(data, payload, flags, player)
		if ok then
			Profiles.changed(player)
			Analytics.stars(player, data.stars - before, data.stars, action)
		end
		return ok, result
	end)
end

withData("summon", function(data, payload, _, player)
	local ok, result
	if payload.free == true then
		ok, result = Summon.free(data, rng)
	else
		ok, result = Summon.roll(data, payload.lucky == true, rng)
	end
	if ok then
		Analytics.onboarding(player, "Summoned")
		Analytics.event(player, "Summon", 1, {
			result.rarity,
			result.heroId,
			if result.free then "free" elseif result.pity then "pity" else "normal",
		})
	end
	return ok, result
end)
withData("setTeam", function(data, payload, flags)
	return PlayerData.setTeam(data, payload.team, flags)
end)
withData("setClass", function(data, payload, _, player)
	local ok, message = PlayerData.setClass(data, payload.classId)
	if ok then
		parade(player)
	end
	return ok, message
end)
withData("setSetting", function(data, payload)
	return PlayerData.setSetting(data, payload.key, payload.on)
end)
withData("unlockChampion", function(data, payload)
	return PlayerData.unlockChampion(data, payload.heroId)
end)
withData("rerollTrait", function(data, payload)
	return PlayerData.rerollTrait(data, payload.heroId, rng)
end)
withData("equipSkin", function(data, payload)
	return PlayerData.equipSkin(data, payload.heroId, payload.skinId)
end)
withData("equipCrystal", function(data, payload)
	return PlayerData.equipCrystal(data, payload.skinId)
end)
withData("buyLook", function(data, payload)
	return Closet.buy(data, payload.id)
end)
withData("wearLook", function(data, payload, _, player)
	local ok, message = Closet.wear(data, payload.classId, payload.slot, payload.id)
	if ok then
		parade(player)
	end
	return ok, message
end)
withData("learnTalent", function(data, payload)
	return Training.learn(data, payload.classId, payload.talentId)
end)
withData("resetTalents", function(data, payload)
	return Training.forget(data, payload.classId)
end)
withData("equipItem", function(data, payload, _, player)
	local ok, message = Training.equip(data, payload.classId, payload.slot, payload.itemId)
	if ok then
		parade(player)
	end
	return ok, message
end)
withData("claimDaily", function(data)
	return Daily.claim(data, Profiles.today())
end)
withData("claimQuest", function(data)
	local ok, result = Daily.claimQuest(data, Profiles.today())
	if ok then
		PassTrack.addXp(data, BattlePass.XP_QUEST)
	end
	return ok, result
end)
withData("claimPass", function(data, payload)
	return PassTrack.claim(data, payload.tier, payload.premium)
end)
withData("buyWithStars", function(data, payload, flags)
	return Purchases.buyWithStars(data, flags, payload.itemKey)
end)
Router.on("buy", Shop.buy)
Router.on("endlessBoard", function(player)
	local week, entries = Leaderboard.top()
	local data = Profiles.get(player)
	local mine
	for _, entry in entries do
		if entry.userId == player.UserId then
			mine = { rank = entry.rank, score = entry.score }
		end
	end
	return true, { week = week, entries = entries, mine = mine, best = data and data.stats.bestEndless or 0 }
end)

-- Players -------------------------------------------------------------------------------------

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		RunHost.onCharacter(player, character)
		if not player:HasAppearanceLoaded() then
			player.CharacterAppearanceLoaded:Wait()
		end
		if player.Character == character then
			parade(player)
		end
	end)
	if not Profiles.load(player) then
		return
	end
	Profiles.changed(player)
	parade(player)
	lobbyDirty = true
	Analytics.onboarding(player, "Joined")
	Shop.loadFlags(player)
end

Shop.start()
Router.start()
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	-- Whatever goes wrong while cleaning up, the save must always be released.
	local ok, err = pcall(leaveEverything, player, true)
	if not ok then
		warn(err)
	end
	Profiles.unload(player)
	friendCache[player] = nil
end)
RunHost.startLoop()

RunService.Heartbeat:Connect(function()
	Profiles.flush()
	if lobbyDirty then
		lobbyDirty = false
		pushLobby()
	end
end)

-- A new UTC day changes the daily reward, the quest and maybe the weekly map.
task.spawn(function()
	local day = Profiles.today()
	while true do
		task.wait(30)
		if Profiles.today() ~= day then
			day = Profiles.today()
			lobbyDirty = true
			for _, player in Players:GetPlayers() do
				Profiles.changed(player)
			end
		end
	end
end)
