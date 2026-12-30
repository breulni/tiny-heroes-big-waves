-- What a player's wins have opened. Pure, so the server gate and the lobby screens cannot disagree.
-- wins = { [mapId] = { [difficultyId] = true } }
local Balance = require(script.Parent.config.Balance)
local Maps = require(script.Parent.config.Maps)
local Difficulties = require(script.Parent.config.Difficulties)

local Progress = {}

-- A fixed map, so adding maps later never takes Endless away from someone.
local ENDLESS_MAP = "VolcanoPath"

local function won(wins, mapId, difficultyId): boolean
	if type(wins) ~= "table" then
		return false
	end
	local map = wins[mapId]
	return type(map) == "table" and map[difficultyId] == true
end

-- The win that opens this map and difficulty. Returns known, mapId, difficultyId (nil when always open).
local function gate(mapId, difficultyId): (boolean, string?, string?)
	if type(mapId) ~= "string" or type(difficultyId) ~= "string" then
		return false
	end
	local index = table.find(Maps.ORDER, mapId)
	local step = table.find(Difficulties.ORDER, difficultyId)
	if not index or not step then
		return false
	end
	if step > 1 then
		return true, mapId, Difficulties.ORDER[step - 1]
	end
	if index > 1 then
		return true, Maps.ORDER[index - 1], Difficulties.ORDER[1]
	end
	return true
end

local function label(mapId: string, difficultyId: string): string
	local name = Maps.defs[mapId].name
	if difficultyId == Difficulties.ORDER[1] then
		return name
	end
	return `{name} {Difficulties.defs[difficultyId].name}`
end

function Progress.isUnlocked(wins, mapId, difficultyId): boolean
	local known, needMap, needDifficulty = gate(mapId, difficultyId)
	if not known then
		return false
	end
	return needMap == nil or won(wins, needMap, needDifficulty)
end

function Progress.isEndlessUnlocked(wins): boolean
	for _, difficultyId in Difficulties.ORDER do
		if won(wins, ENDLESS_MAP, difficultyId) then
			return true
		end
	end
	return false
end

-- Short instruction for a locked choice, nil when it is open or unknown.
function Progress.requirement(wins, mapId, difficultyId): string?
	local known, needMap, needDifficulty = gate(mapId, difficultyId)
	if not known or not needMap or won(wins, needMap, needDifficulty) then
		return nil
	end
	return `Win {Maps.defs[needMap].name} on {Difficulties.defs[needDifficulty].name}`
end

Progress.ENDLESS_MAP = ENDLESS_MAP

function Progress.endlessRequirement(): string
	return `Win {Maps.defs[ENDLESS_MAP].name} on {Difficulties.defs[Difficulties.ORDER[1]].name}`
end

-- The last map in order that is open on the first difficulty.
function Progress.furthestMap(wins): string
	local furthest = Maps.ORDER[1]
	for _, mapId in Maps.ORDER do
		if Progress.isUnlocked(wins, mapId, Difficulties.ORDER[1]) then
			furthest = mapId
		end
	end
	return furthest
end

function Progress.newlyUnlocked(winsBefore, winsAfter): { string }
	local names = {}
	for _, mapId in Maps.ORDER do
		for _, difficultyId in Difficulties.ORDER do
			if
				not Progress.isUnlocked(winsBefore, mapId, difficultyId)
				and Progress.isUnlocked(winsAfter, mapId, difficultyId)
			then
				table.insert(names, label(mapId, difficultyId))
			end
		end
	end
	if not Progress.isEndlessUnlocked(winsBefore) and Progress.isEndlessUnlocked(winsAfter) then
		table.insert(names, "Endless")
	end
	return names
end

-- Monster health factor for the leader of a new run: lower after defeats, until the very first win.
function Progress.mercy(stats, mapId, difficultyId, mode): number
	local isFirstMap = mapId == Maps.ORDER[1] and difficultyId == Difficulties.ORDER[1] and mode == "story"
	if not isFirstMap or stats.wins > 0 then
		return 1
	end
	return 1 - Balance.MERCY_PER_LOSS * math.min(stats.runs, Balance.MERCY_MAX_LOSSES)
end

-- Stars for a full win without teammates. Longer and later maps pay more, so moving on is always worth it.
function Progress.winStars(mapId: string, difficultyId: string): number
	local map = Maps.defs[mapId]
	return math.floor(
		Difficulties.defs[difficultyId].stars * map.waves / Balance.STAR_WAVES * (map.stars or 1) + 1e-6
	)
end

return Progress
