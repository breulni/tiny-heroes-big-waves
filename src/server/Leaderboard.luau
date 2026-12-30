-- Weekly endless leaderboard. Weeks run Monday to Sunday (UTC), the map changes with the week.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)

local Leaderboard = {}

local REFRESH = 60
local TOP = 25
local cache = { week = -1, at = -math.huge, entries = {} }
local reading = false
local names = {}
local sessionScores = {} -- also shown when data stores are unavailable (Studio, outages)

function Leaderboard.week(now: number?)
	return math.floor((math.floor((now or os.time()) / 86400) + 3) / 7)
end

function Leaderboard.map(now: number?)
	return Maps.ORDER[Leaderboard.week(now) % #Maps.ORDER + 1]
end

local function store(week)
	return DataStoreService:GetOrderedDataStore("EndlessWeek_" .. week)
end

local function nameOf(userId)
	if not names[userId] then
		local player = Players:GetPlayerByUserId(userId)
		local ok, name = true, player and player.Name
		if not name then
			ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		end
		if not ok or not name then
			return "Player"
		end
		names[userId] = name
	end
	return names[userId]
end

-- week is the week in which the run started, so a run over midnight counts for the map it was played on.
function Leaderboard.submit(userId: number, waves: number, week: number)
	if waves < 1 then
		return
	end
	sessionScores[week] = sessionScores[week] or {}
	sessionScores[week][userId] = math.max(sessionScores[week][userId] or 0, waves)
	task.spawn(function()
		local ok, err = pcall(function()
			store(week):UpdateAsync("User_" .. userId, function(old)
				return if old and old >= waves then nil else waves, { userId }
			end)
		end)
		if ok then
			cache.at = -math.huge
		elseif not game:GetService("RunService"):IsStudio() then
			warn("leaderboard", err)
		end
	end)
end

function Leaderboard.top()
	local week = Leaderboard.week()
	-- Simultaneous requests share one read.
	while reading do
		task.wait(0.1)
	end
	if cache.week == week and os.clock() - cache.at < REFRESH then
		return week, cache.entries
	end
	reading = true
	local scores = table.clone(sessionScores[week] or {})
	pcall(function()
		for _, entry in store(week):GetSortedAsync(false, TOP):GetCurrentPage() do
			local userId = tonumber(string.match(entry.key, "%d+"))
			if userId then
				scores[userId] = math.max(scores[userId] or 0, entry.value)
			end
		end
	end)
	local entries = {}
	for userId, score in scores do
		table.insert(entries, { userId = userId, score = score })
	end
	table.sort(entries, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.userId < b.userId
	end)
	for rank = #entries, 1, -1 do
		if rank > TOP then
			entries[rank] = nil
		else
			entries[rank].rank = rank
			entries[rank].name = nameOf(entries[rank].userId)
		end
	end
	cache.week, cache.at, cache.entries = week, os.clock(), entries
	reading = false
	return week, entries
end

return Leaderboard
