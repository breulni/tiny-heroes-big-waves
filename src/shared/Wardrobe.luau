-- Who owns which look. Pure reading, for the server (saved data) and the client (the profile it was sent).
-- An earned look is not saved: it follows from the statistics, which only grow.
local Looks = require(script.Parent.config.Looks)
local Skins = require(script.Parent.config.Skins)
local Items = require(script.Parent.config.Items)
local Build = require(script.Parent.Build)

local Wardrobe = {}

-- what a goal asks, per statistic
Wardrobe.GOALS = {
	runs = "Finish %d battle",
	wins = "Win %d battles",
	kills = "Slay %d monsters",
	bosses = "Defeat %d bosses",
	waves = "Clear %d waves",
	bestEndless = "Reach wave %d in Endless",
	maps = "Win %d different maps or difficulties",
}

function Wardrobe.get(id: any)
	return if type(id) == "string" then Looks.defs[id] or Skins.defs[id] else nil
end

local function have(data, stat: string): number
	if stat ~= "maps" then
		return data.stats[stat] or 0
	end
	local count = 0
	for _, won in data.wins do
		for _, done in won do
			count += if done then 1 else 0
		end
	end
	return count
end

-- How far a player is with an earned look: have, need.
function Wardrobe.progress(data, id: string): (number, number)
	local goal = Wardrobe.get(id).goal
	return math.min(have(data, goal[1]), goal[2]), goal[2]
end

function Wardrobe.goalText(id: string): string
	local goal = Wardrobe.get(id).goal
	return string.format(Wardrobe.GOALS[goal[1]], goal[2])
end

function Wardrobe.owns(data, id: any): boolean
	local def = Wardrobe.get(id)
	if not def then
		return false
	end
	local bought = if Looks.defs[id] then data.looks else data.skins
	if bought and bought[id] == true then
		return true
	end
	if not def.goal then
		return false
	end
	local now, need = Wardrobe.progress(data, id)
	return now >= need
end

-- What the hero of this player looks like: a look goes over the gear that was won, gear over the standard outfit.
function Wardrobe.outfit(data, classId: string): { weapon: string?, armor: string? }
	local worn = data.wear and data.wear[classId] or {}
	return {
		weapon = worn.weapon or Build.worn(data, classId, "weapon"),
		armor = worn.armor or Build.worn(data, classId, "armor"),
	}
end

-- A weapon or armor by id, whether it is a look or gear.
function Wardrobe.visible(id: any)
	return if type(id) == "string" then Looks.defs[id] or Items.defs[id] else nil
end

-- Everything this player has earned by playing, to notice what is new after a battle.
function Wardrobe.earned(data): { string }
	local list = {}
	for _, source in { Looks, Skins } do
		for _, id in source.ORDER do
			if source.defs[id].goal and Wardrobe.owns(data, id) then
				table.insert(list, id)
			end
		end
	end
	return list
end

return Wardrobe
