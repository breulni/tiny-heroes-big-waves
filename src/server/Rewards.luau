-- Turns what happened in a run into stars, experience, wins and quest progress. Pure except for the inputs.
local Shared = game:GetService("ReplicatedStorage").Shared
local BattlePass = require(Shared.config.BattlePass)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Build = require(Shared.Build)
local Items = require(Shared.config.Items)
local Daily = require(script.Parent.Daily)
local PassTrack = require(script.Parent.PassTrack)
local Training = require(script.Parent.Training)

local Rewards = {}

-- sim and userId say which hero learns from it.
function Rewards.waveCleared(data, today, sim, userId)
	data.stats.waves += 1
	PassTrack.addXp(data, BattlePass.XP_PER_WAVE)
	Daily.raise(data, today, "wave")
	local fighter = sim and sim.fighters[userId]
	if fighter then
		Training.wave(data, fighter.classId, sim)
	end
end

-- Stars for a run, minus what this player already got from it by leaving and coming back.
local function payStars(data, flags, sim, userId)
	local player = sim.players[userId]
	local reward = sim:reward(userId)
	local stars = math.max(reward.stars * (if flags.doubleStars then 2 else 1) - (player.starsPaid or 0), 0)
	player.starsPaid = (player.starsPaid or 0) + stars
	data.stars += stars
	if not player.counted then
		player.counted = true
		data.stats.runs += 1
		-- Win or lose, the first run always ends with a new hero.
		if data.stats.runs == 1 then
			data.freeSummons += 1
		end
	end
	if sim.mode == "endless" then
		data.stats.bestEndless = math.max(data.stats.bestEndless, player.wavesPresent)
	end
	return stars, reward
end

-- Gear for a finished battle: one item for a win, in endless one for every ten waves. Paid once per run.
local function payLoot(data, sim, userId, won, rng)
	local player, fighter = sim.players[userId], sim.fighters[userId]
	if not fighter then
		return {}
	end
	local count = if sim.mode == "endless"
		then player.wavesPresent // Items.ENDLESS_WAVES
		elseif won then 1
		else 0
	local list = {}
	for _ = (player.lootPaid or 0) + 1, count do
		table.insert(list, Training.loot(data, fighter.classId, sim.difficultyId, rng))
	end
	player.lootPaid = math.max(player.lootPaid or 0, count)
	return list
end

-- Leaving before the end. Only endless pays then, because leaving is a normal way to finish it.
function Rewards.leave(data, flags, sim, userId, rng)
	if sim.mode == "endless" then
		payLoot(data, sim, userId, false, rng or math.random)
	end
	return (payStars(data, flags, sim, userId))
end

local function copyWins(wins)
	local copy = {}
	for mapId, won in wins do
		copy[mapId] = table.clone(won)
	end
	return copy
end

-- Everyone who played, best damage first, for the result screen.
local function team(sim)
	local list = {}
	for _, member in sim.players do
		if member.present or member.wavesPresent > 0 then
			table.insert(list, {
				userId = member.userId,
				name = member.name,
				damage = math.floor(member.damage),
				bond = math.floor(member.bond),
				kills = member.kills,
			})
		end
	end
	table.sort(list, function(a, b)
		return if a.damage ~= b.damage then a.damage > b.damage else a.userId < b.userId
	end)
	return list
end

-- The next map in order, when this run opened it.
local function nextMap(sim, winsBefore, winsAfter)
	local id = Maps.ORDER[(table.find(Maps.ORDER, sim.mapId) or 0) + 1]
	if
		id
		and not Progress.isUnlocked(winsBefore, id, "Normal")
		and Progress.isUnlocked(winsAfter, id, "Normal")
	then
		return id
	end
	return nil
end

-- Applies the end of a run for one player and returns the result screen data.
function Rewards.finish(data, flags, sim, userId, today, rng)
	local player = sim.players[userId]
	local won = sim.phase == "won"
	local winsBefore = copyWins(data.wins)
	local bestBefore = data.stats.bestEndless
	local stars, reward = payStars(data, flags, sim, userId)
	data.luckyTickets += reward.luckyTickets
	data.stats.kills += player.kills
	-- Dropping in at the end of someone else's run does not count as your win.
	local fighter = sim.fighters[userId]
	local counts = won and reward.share >= 0.5
	local firstWin = counts and not (data.wins[sim.mapId] and data.wins[sim.mapId][sim.difficultyId])
	if counts then
		data.stats.wins += 1
		data.wins[sim.mapId] = data.wins[sim.mapId] or {}
		data.wins[sim.mapId][sim.difficultyId] = true
		PassTrack.addXp(data, BattlePass.XP_WIN)
		Daily.raise(data, today, "win")
		if fighter then
			Training.win(data, fighter.classId, sim)
		end
	end
	local loot = payLoot(data, sim, userId, counts, rng or math.random)
	local unlocked = Progress.newlyUnlocked(winsBefore, data.wins)
	return {
		won = won,
		firstWin = firstWin, -- on this map and difficulty
		wave = sim.cleared,
		totalWaves = sim.totalWaves,
		mode = sim.mode,
		mapId = sim.mapId,
		difficultyId = sim.difficultyId,
		stars = stars,
		luckyTickets = reward.luckyTickets,
		newBest = data.stats.bestEndless > bestBefore,
		nextMap = nextMap(sim, winsBefore, data.wins),
		team = team(sim),
		relics = table.clone(sim.relicList),
		loot = loot,
		hero = fighter and {
			classId = fighter.classId,
			xp = Build.xp(data, fighter.classId),
			before = (sim.players[userId].xpBefore or {})[fighter.classId],
		},
		freeSummon = data.freeSummons > 0,
		wavesShort = if won or not sim.totalWaves then nil else sim.totalWaves - sim.cleared,
		unlocked = if #unlocked > 0 then table.concat(unlocked, ", ") else nil,
		stats = { kills = player.kills, damage = math.floor(player.damage), placed = player.placed },
	}
end

return Rewards
