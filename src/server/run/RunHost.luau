-- Hosts running games: gives each party an arena, steps the simulations, and replicates them.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Skins = require(Shared.config.Skins)
local ArenaBuilder = require(Server.world.ArenaBuilder)
local LandKeeper = require(Server.world.LandKeeper)
local RunSim = require(script.Parent.RunSim)
local Waves = require(script.Parent.Waves)
local Snapshot = require(script.Parent.Snapshot)
local Avatars = require(script.Parent.Avatars)
local Net = require(Server.Net)
local Profiles = require(Server.Profiles)
local PlayerData = require(Server.PlayerData)
local Rewards = require(Server.Rewards)
local Daily = require(Server.Daily)
local Leaderboard = require(Server.Leaderboard)
local Analytics = require(Server.Analytics)
local Progress = require(Shared.Progress)
local Terrain = require(Shared.Terrain)
local Build = require(Shared.Build)
local Difficulties = require(Shared.config.Difficulties)

local RunHost = {}

local SNAPSHOT_EVERY = 2 -- ticks
local STATE_EVERY = 0.2 -- seconds between state pushes at most
local ARENA_ROW_Z = 3000
local FIRST_DIFFICULTY = Difficulties.ORDER[1]

local runs = {} -- [runId] = run
local runByUser = {}
local usedArenas = {}
local templates = {}
local nextRunId = 1

RunHost.onPartyChanged = function(_party) end -- set by Main
RunHost.onReturnToLobby = function(_player) end

local function present(run)
	local list = {}
	for userId, player in run.members do
		if player.Parent == Players then
			table.insert(list, player)
		else
			run.members[userId] = nil
		end
	end
	return list
end

local function broadcast(run, channel, data)
	for _, player in present(run) do
		Net.push(player, channel, data)
	end
end

-- Seconds and votes in a form the client can show. User ids become text: numbers would make a sparse array.
local function choiceView(sim)
	local choice = sim.relicChoice
	if not choice then
		return nil
	end
	local votes = {}
	for userId, index in choice.votes do
		votes[tostring(userId)] = index
	end
	return { options = choice.options, left = choice.left, votes = votes }
end

local function fullState(run)
	local sim = run.sim
	local towers, list = {}, {}
	for id, tower in sim.towers do
		towers[tostring(id)] = {
			id = id,
			heroId = tower.heroId,
			slot = tower.slot,
			owner = tower.owner,
			ownerName = tower.ownerName,
			level = tower.level,
			spent = tower.spent,
			trait = tower.trait,
			skin = tower.skin,
			champion = tower.champion,
			targeting = tower.targeting,
			stunnedLeft = math.max(0, (tower.stunnedUntil - sim.time) / sim.speed),
			readyIn = math.max(0, (tower.specialAt - sim.time) / sim.speed),
		}
	end
	for userId, player in sim.players do
		if player.present then
			table.insert(list, { userId = userId, name = player.name })
		end
	end
	table.sort(list, function(a, b)
		return a.userId < b.userId
	end)
	return {
		runId = run.id,
		mapId = sim.mapId,
		difficultyId = sim.difficultyId,
		mode = sim.mode,
		origin = run.origin,
		leader = run.party.leader,
		phase = sim.phase,
		wave = sim.wave,
		totalWaves = sim.totalWaves,
		prepLeft = sim.prepLeft,
		coins = sim.coins,
		lives = sim.lives,
		maxLives = sim.maxLives,
		speed = sim.speed,
		energy = sim.energy, -- 0..1, at 1 the overdrive action is ready
		overdriveLeft = math.max(0, (sim.overdriveUntil - sim.time) / sim.speed),
		relics = table.clone(sim.relicList),
		relicChoice = choiceView(sim),
		preview = Waves.preview(sim.mapId, sim.wave),
		earlyBonus = sim:earlyBonus(),
		lastStand = sim.lastStandUsed,
		openPaths = Maps.openPaths(sim.mapId, sim.wave),
		players = list,
		towers = towers,
	}
end

local function pushState(run)
	local sim = run.sim
	if sim.dirty then
		broadcast(run, "run", fullState(run))
	elseif sim.light then
		broadcast(run, "runDelta", { coins = sim.coins, lives = sim.lives, energy = sim.energy })
	end
	sim.dirty, sim.light = false, false
	run.lastPush = os.clock()
end

local function teleport(player: Player, cframe: CFrame)
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(cframe + Vector3.new((math.random() - 0.5) * 8, 3.5, (math.random() - 0.5) * 8))
	end
end

local START_AHEAD = 17 -- studs from the crystal towards the middle

-- In front of the crystal with the road in sight, unless something else is there.
local function spawnCFrame(run)
	local spot = run.arena:FindFirstChild("PlayerSpawn", true)
	local at = if spot then spot.Position else run.origin
	local x, z = run.sim.map.crystal[1], run.sim.map.crystal[2]
	local far = math.sqrt(x * x + z * z)
	if far > START_AHEAD * 2 then
		local share = 1 - START_AHEAD / far
		if not Terrain.at(run.sim.mapId, x * share, z * share) then
			at = run.origin + Vector3.new(x * share, at.Y - run.origin.Y, z * share)
		end
	end
	return CFrame.new(at)
end

-- Heroes start and come back where the avatars of the players appear.
local function placeSpawn(run)
	local at = spawnCFrame(run).Position - run.origin
	run.sim.spawn = { at.X, at.Z }
end

local function paintCrystal(run)
	local leader = Players:GetPlayerByUserId(run.party.leader)
	local data = leader and Profiles.get(leader)
	local skin = data and Skins.defs[data.crystalSkin]
	local gem = run.arena:FindFirstChild("Gem", true)
	if skin and gem then
		gem.Color = skin.color
	end
end

local function buildArena(mapId, origin)
	templates[mapId] = templates[mapId] or ArenaBuilder.build(mapId)
	local arena = templates[mapId]:Clone()
	arena:PivotTo(CFrame.new(origin))
	-- Persistent only for the players inside, so the overview camera always sees the whole map.
	arena.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	arena.Name = "Arena_" .. mapId
	arena.Parent = workspace
	return arena
end

local function enter(run, player: Player)
	local data = Profiles.get(player)
	if not data then
		return false, "Your save is still loading."
	end
	local ok, message = run.sim:addPlayer(player.UserId, player.DisplayName, PlayerData.loadout(data))
	if not ok then
		return false, message
	end
	local simPlayer = run.sim.players[player.UserId]
	simPlayer.xpBefore = simPlayer.xpBefore or {}
	simPlayer.xpBefore[data.class] = simPlayer.xpBefore[data.class] or Build.xp(data, data.class)
	run.members[player.UserId] = player
	runByUser[player.UserId] = run
	run.arena:AddPersistentPlayer(player)
	Net.push(player, "result", nil)
	Net.push(player, "run", fullState(run))
	-- Someone who joins mid wave first needs to know every monster that is already walking.
	local catchUp = {}
	for _, monster in run.sim.monsters do
		table.insert(catchUp, {
			t = "spawn",
			id = monster.id,
			kind = monster.kind,
			path = monster.pathIndex,
			dist = monster.dist,
		})
	end
	if #catchUp > 0 then
		Net.push(player, "events", catchUp)
	end
	local target = spawnCFrame(run)
	task.spawn(function()
		pcall(player.RequestStreamAroundAsync, player, target.Position, 3)
		if runByUser[player.UserId] == run then
			teleport(player, target)
			Avatars.dress(run, player)
		end
	end)
	Analytics.onboarding(player, "StartedRun")
	return true
end

local function newSim(party)
	local sim = RunSim.new(party.mapId, party.difficultyId, party.mode)
	local leader = Players:GetPlayerByUserId(party.leader)
	local data = leader and Profiles.get(leader)
	if data then
		sim.mercy = Progress.mercy(data.stats, party.mapId, party.difficultyId, party.mode)
	end
	return sim
end

function RunHost.of(userId: number)
	return runByUser[userId]
end

function RunHost.start(party)
	local arenaIndex = 1
	while usedArenas[arenaIndex] do
		arenaIndex += 1
	end
	local origin = Vector3.new((arenaIndex - 1) * Maps.ARENA_SPACING, 0, ARENA_ROW_Z)
	local run = {
		id = nextRunId,
		party = party,
		arenaIndex = arenaIndex,
		origin = origin,
		arena = buildArena(party.mapId, origin),
		sim = newSim(party),
		members = {},
		fought = {}, -- [userId] = true once this player attacked in this run
		accumulator = 0,
		tick = 0,
		lastPush = 0,
		week = Leaderboard.week(),
	}
	usedArenas[arenaIndex] = true -- only now, so a failed build never blocks an arena
	LandKeeper.lay(arenaIndex, party.mapId, origin)
	placeSpawn(run)
	nextRunId += 1
	runs[run.id] = run
	party.state, party.wave, party.runId = "running", 1, run.id
	paintCrystal(run)
	for _, member in table.clone(party.members) do
		local player = Players:GetPlayerByUserId(member.userId)
		if player then
			enter(run, player)
		end
	end
	RunHost.onPartyChanged(party)
	return run
end

function RunHost.join(party, player: Player)
	local run = party.runId and runs[party.runId]
	if not run then
		return false, "That run is gone."
	end
	return enter(run, player)
end

local function destroy(run)
	if runs[run.id] ~= run then
		return
	end -- two players disconnecting together both end up here
	runs[run.id] = nil
	usedArenas[run.arenaIndex] = nil
	run.arena:Destroy()
end

-- Takes a player out of the run, for leaving as well as disconnecting.
function RunHost.leave(player: Player, disconnected: boolean?)
	local run = runByUser[player.UserId]
	if not run then
		return
	end
	runByUser[player.UserId] = nil
	run.members[player.UserId] = nil
	-- Raises for a player who already disconnected, and Roblox forgets those by itself.
	if not disconnected then
		run.arena:RemovePersistentPlayer(player)
	end
	local simPlayer = run.sim.players[player.UserId]
	local data, flags = Profiles.get(player)
	if data and simPlayer and not run.finished and simPlayer.wavesPresent > 0 then
		local stars = Rewards.leave(data, flags, run.sim, player.UserId)
		Analytics.stars(player, stars, data.stars, "Run")
		if run.sim.mode == "endless" then
			Leaderboard.submit(player.UserId, simPlayer.wavesPresent, run.week)
		end
		Profiles.changed(player)
		Analytics.event(
			player,
			"RunLeft",
			run.sim.wave,
			{ run.sim.mapId, run.sim.difficultyId, tostring(run.sim:playerCount()) }
		)
	end
	run.sim:removePlayer(player.UserId)
	if not disconnected then
		Avatars.undress(player)
		Net.push(player, "result", nil)
		Net.push(player, "run", nil)
		RunHost.onReturnToLobby(player)
	end
	if #present(run) == 0 then
		destroy(run)
	end
end

-- Swaps the arena under a finished run. Building may yield, so everything is checked again afterwards.
local function changeMap(run, mapId)
	local leader = Players:GetPlayerByUserId(run.party.leader)
	local data = leader and Profiles.get(leader)
	if run.party.mode ~= "story" or type(mapId) ~= "string" or not Maps.get(mapId) then
		return false, "Unknown map."
	end
	if not data or not Progress.isUnlocked(data.wins, mapId, FIRST_DIFFICULTY) then
		return false, "You have not unlocked this yet."
	end
	if run.moving then
		return false, "Already on the way."
	end
	run.moving = true
	local ok, arena = pcall(buildArena, mapId, run.origin)
	run.moving = false
	if not ok then
		warn("arena", arena)
		return false, "That did not work, try again."
	end
	if runs[run.id] ~= run then
		arena:Destroy()
		return false, "That run is gone."
	end
	run.arena:Destroy()
	run.arena = arena
	LandKeeper.lay(run.arenaIndex, mapId, run.origin)
	run.party.mapId, run.party.difficultyId = mapId, FIRST_DIFFICULTY
	return true
end

-- mapId (optional): go on with the whole team on another map that the leader has opened.
function RunHost.again(run, mapId: string?)
	if not run.sim:isOver() or run.moving then
		return false, "The run is still going."
	end
	if run.sim.mode == "endless" and run.party.mapId ~= Leaderboard.map() then
		return false, "A new week, a new map! Start again from the lobby."
	end
	if mapId ~= nil and mapId ~= run.party.mapId then
		local ok, message = changeMap(run, mapId)
		if not ok then
			return false, message
		end
	end
	local id = nextRunId
	nextRunId += 1
	runs[run.id] = nil
	run.id = id
	runs[id] = run
	run.sim = newSim(run.party)
	run.fought = {}
	placeSpawn(run)
	run.week = Leaderboard.week()
	run.finished = false
	run.party.state, run.party.wave, run.party.runId = "running", 1, id
	paintCrystal(run)
	for _, player in present(run) do
		enter(run, player)
	end
	RunHost.onPartyChanged(run.party)
	return true
end

local function finish(run)
	run.finished = true
	run.party.state = "ended"
	local sim = run.sim
	local today = Profiles.today()
	for _, player in present(run) do
		local data, flags = Profiles.get(player)
		if data and sim.players[player.UserId] then
			local result = Rewards.finish(data, flags, sim, player.UserId, today)
			if sim.mode == "endless" then
				Leaderboard.submit(player.UserId, sim.players[player.UserId].wavesPresent, run.week)
			end
			Profiles.changed(player)
			Net.push(player, "result", result)
			Analytics.stars(player, result.stars, data.stars, "Run")
			Analytics.onboarding(player, "FinishedRun")
			Analytics.event(player, if result.won then "RunWon" else "RunLost", sim.wave, {
				sim.mapId,
				sim.difficultyId,
				tostring(sim:playerCount()),
			})
		end
	end
	RunHost.onPartyChanged(run.party)
end

local function handleEvents(run, events)
	local today
	for _, event in events do
		if event.t == "cleared" or (event.t == "death" and event.boss) then
			today = today or Profiles.today()
			for _, player in present(run) do
				local data = Profiles.get(player)
				local simPlayer = run.sim.players[player.UserId]
				local credited = event.t == "death" or (simPlayer and simPlayer.creditedWave == event.wave)
				if data and credited then
					if event.t == "cleared" then
						Rewards.waveCleared(data, today, run.sim, player.UserId)
						if event.wave == 1 then
							Analytics.onboarding(player, "ClearedWave1")
						end
						if event.wave % 5 == 0 then
							Analytics.event(
								player,
								"WaveCleared",
								event.wave,
								{ run.sim.mapId, run.sim.difficultyId, tostring(run.sim:playerCount()) }
							)
						end
					else
						data.stats.bosses += 1
						Daily.raise(data, today, "boss")
					end
					Profiles.changed(player)
				end
			end
		end
		if event.t == "down" then
			local spot = spawnCFrame(run).Position
			Avatars.down(run.members[event.user], CFrame.new(spot.X, run.origin.Y, spot.Z))
		elseif event.t == "up" then
			Avatars.up(run.members[event.user])
		end
		if event.t == "wave" then
			run.party.wave = event.wave
			RunHost.onPartyChanged(run.party)
		end
	end
end

function RunHost.step(dt: number)
	-- Studio only: playtests set this attribute on the server to get through a full run quickly.
	if RunService:IsStudio() then
		dt *= workspace:GetAttribute("TestSpeed") or 1
	end
	for _, run in table.clone(runs) do
		if #present(run) == 0 then
			destroy(run)
			continue
		end
		-- A long hitch is caught up over a few frames instead of in one spike.
		run.accumulator = math.min(run.accumulator + dt, 1)
		while run.accumulator >= Balance.TICK do
			run.accumulator -= Balance.TICK
			run.tick += 1
			Avatars.read(run)
			run.sim:step(Balance.TICK)
			Avatars.show(run)
			if run.tick % SNAPSHOT_EVERY == 0 and #run.sim.monsters > 0 then
				local packet = Snapshot.encode(run.id, run.sim.monsters, run.sim.time)
				for _, player in present(run) do
					Net.snapshot:FireClient(player, packet)
				end
			end
		end
		local events = run.sim:drainEvents()
		if #events > 0 then
			handleEvents(run, events)
			broadcast(run, "events", events)
		end
		if (run.sim.dirty or run.sim.light) and os.clock() - run.lastPush >= STATE_EVERY then
			pushState(run)
		end
		if run.sim:isOver() and not run.finished then
			finish(run)
		end
	end
end

-- Player intentions, already rate limited and type checked by the router.
function RunHost.action(player: Player, name: string, payload)
	local run = runByUser[player.UserId]
	if not run then
		return false, "You are not in a run."
	end
	local sim, userId = run.sim, player.UserId
	local isLeader = run.party.leader == userId
	local ok, result
	if name == "place" then
		ok, result = sim:place(userId, payload.heroId, payload.slot)
	elseif name == "upgrade" then
		ok, result = sim:upgrade(userId, payload.towerId)
	elseif name == "sell" then
		ok, result = sim:sell(userId, payload.towerId)
	elseif name == "special" then
		ok, result = sim:special(userId, payload.towerId)
	elseif name == "overdrive" then
		ok, result = sim:overdrive(userId)
	elseif name == "target" then
		ok, result = sim:target(userId, payload.towerId, payload.mode)
	elseif name == "relic" then
		ok, result = sim:chooseRelic(userId, payload.index)
	elseif name == "attack" then
		ok, result = sim:attack(userId)
	elseif name == "skill" then
		ok, result = sim:skill(userId)
	elseif not isLeader then
		return false, "Only the party leader can do that."
	elseif name == "startWave" then
		if sim:isOver() then
			return false, "The run is over."
		end
		ok, result = sim:startWave()
	elseif name == "setSpeed" then
		ok, result = sim:setSpeed(payload.speed)
	elseif name == "again" then
		return RunHost.again(run, payload.mapId)
	end
	if ok then
		run.lastPush = 0 -- answer actions without delay
		local data = Profiles.get(player)
		if data then
			local today, changed = Profiles.today(), false
			if name == "place" then
				changed = Daily.raise(data, today, "place")
				Analytics.onboarding(player, "PlacedHero")
				Analytics.event(player, "HeroPlaced", 1, { payload.heroId, sim.mapId })
			elseif name == "special" then
				changed = Daily.raise(data, today, "special")
			elseif name == "upgrade" then
				Analytics.onboarding(player, "UpgradedHero")
				if sim.towers[payload.towerId].level == 4 then
					Analytics.onboarding(player, "EvolvedHero")
					changed = Daily.raise(data, today, "evolve")
				end
			elseif name == "attack" and not run.fought[userId] then
				run.fought[userId] = true
				data.stats.fights = (data.stats.fights or 0) + 1
				changed = true
				Analytics.onboarding(player, "BecameHero")
				Analytics.event(player, "BecameHero", sim.wave, { sim.fighters[userId].classId, sim.mapId })
			elseif name == "relic" then
				Analytics.event(player, "RelicVote", payload.index, { sim.mapId })
			end
			if changed then
				Profiles.changed(player)
			end
		end
	end
	return ok, result
end

-- A respawned character goes back to its arena instead of the lobby.
function RunHost.onCharacter(player: Player, character: Model)
	local run = runByUser[player.UserId]
	if not run then
		return
	end
	character:WaitForChild("HumanoidRootPart", 5)
	task.wait()
	if runByUser[player.UserId] == run then
		teleport(player, spawnCFrame(run))
		Avatars.dress(run, player)
	end
end

function RunHost.startLoop()
	RunService.Heartbeat:Connect(RunHost.step)
end

function RunHost.count()
	local count = 0
	for _ in runs do
		count += 1
	end
	return count
end

return RunHost
