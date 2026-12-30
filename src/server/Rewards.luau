-- Turns what happened in a run into stars, experience, wins and quest progress. Pure except for the inputs.
local Shared = game:GetService("ReplicatedStorage").Shared
local BattlePass = require(Shared.config.BattlePass)
local Progress = require(Shared.Progress)
local Daily = require(script.Parent.Daily)
local PassTrack = require(script.Parent.PassTrack)

local Rewards = {}

function Rewards.waveCleared(data, today)
	data.stats.waves += 1
	PassTrack.addXp(data, BattlePass.XP_PER_WAVE)
	Daily.raise(data, today, "wave")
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
	end
	if sim.mode == "endless" then
		data.stats.bestEndless = math.max(data.stats.bestEndless, player.wavesPresent)
	end
	return stars, reward
end

-- Leaving before the end. Only endless pays then, because leaving is a normal way to finish it.
function Rewards.leave(data, flags, sim, userId)
	return (payStars(data, flags, sim, userId))
end

local function copyWins(wins)
	local copy = {}
	for mapId, won in wins do
		copy[mapId] = table.clone(won)
	end
	return copy
end

-- Applies the end of a run for one player and returns the result screen data.
function Rewards.finish(data, flags, sim, userId, today)
	local player = sim.players[userId]
	local won = sim.phase == "won"
	local winsBefore = copyWins(data.wins)
	local bestBefore = data.stats.bestEndless
	local stars, reward = payStars(data, flags, sim, userId)
	data.luckyTickets += reward.luckyTickets
	data.stats.kills += player.kills
	-- Dropping in at the end of someone else's run does not count as your win.
	if won and reward.share >= 0.5 then
		data.stats.wins += 1
		data.wins[sim.mapId] = data.wins[sim.mapId] or {}
		data.wins[sim.mapId][sim.difficultyId] = true
		PassTrack.addXp(data, BattlePass.XP_WIN)
		Daily.raise(data, today, "win")
	end
	local unlocked = Progress.newlyUnlocked(winsBefore, data.wins)
	return {
		won = won,
		wave = sim.cleared,
		totalWaves = sim.totalWaves,
		mode = sim.mode,
		mapId = sim.mapId,
		difficultyId = sim.difficultyId,
		stars = stars,
		luckyTickets = reward.luckyTickets,
		newBest = data.stats.bestEndless > bestBefore,
		unlocked = if #unlocked > 0 then table.concat(unlocked, ", ") else nil,
		stats = { kills = player.kills, damage = math.floor(player.damage), placed = player.placed },
	}
end

return Rewards
