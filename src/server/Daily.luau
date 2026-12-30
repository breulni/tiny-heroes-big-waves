-- Daily reward streak and daily quest. The caller passes the server's UTC day number, never the client's.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.config.Daily)

local Daily = {}

function Daily.dayNumber(unixTime)
	return math.floor(unixTime / 86400)
end

function Daily.state(data, today)
	local daily = data.daily
	if today <= daily.lastDay then
		return { day = math.max(daily.streak, 1), canClaim = false }
	end
	local streak = if today == daily.lastDay + 1 then daily.streak % #Config.REWARDS + 1 else 1
	return { day = streak, canClaim = true }
end

function Daily.claim(data, today)
	local state = Daily.state(data, today)
	if not state.canClaim then
		return false, "Come back tomorrow!"
	end
	local stars = Config.REWARDS[state.day]
	data.daily.lastDay = today
	data.daily.streak = state.day
	data.stars += stars
	return true, { stars = stars }
end

function Daily.questFor(day)
	return Config.QUESTS[day % #Config.QUESTS + 1]
end

function Daily.refreshQuest(data, today)
	if today > data.quest.day then
		data.quest = { day = today, progress = 0, claimed = false }
	end
end

-- Returns true when the progress changed.
function Daily.raise(data, today, event, amount)
	Daily.refreshQuest(data, today)
	local quest = Daily.questFor(data.quest.day)
	if quest.event ~= event or data.quest.progress >= quest.goal then
		return false
	end
	data.quest.progress = math.min(quest.goal, data.quest.progress + (amount or 1))
	return true
end

function Daily.claimQuest(data, today)
	Daily.refreshQuest(data, today)
	local quest = Daily.questFor(data.quest.day)
	if data.quest.claimed then
		return false, "Already claimed. New quest tomorrow!"
	end
	if data.quest.progress < quest.goal then
		return false, "Quest not finished yet."
	end
	data.quest.claimed = true
	data.stars += Config.QUEST_STARS
	return true, { stars = Config.QUEST_STARS }
end

return Daily
