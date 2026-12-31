-- Buying and wearing looks. Pure rules on saved data; the client only names a look, never a price.
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Looks = require(Shared.config.Looks)
local Skins = require(Shared.config.Skins)
local Wardrobe = require(Shared.Wardrobe)

local Closet = {}

function Closet.buy(data, id)
	local def = Wardrobe.get(id)
	-- skins from the shop and the pass have their own way in (Purchases, PassTrack)
	if not def or not def.stars or (Skins.defs[id] and def.source ~= "stars") then
		return false, "That can't be bought with stars."
	end
	if Wardrobe.owns(data, id) then
		return false, "You already own this."
	end
	if data.stars < def.stars then
		return false, "Not enough stars."
	end
	data.stars -= def.stars
	if Looks.defs[id] then
		data.looks[id] = true
	else
		data.skins[id] = true
	end
	return true
end

-- id = nil takes the look off: back to the gear every hero starts with.
function Closet.wear(data, classId, slot, id)
	if not Classes.get(classId) or type(slot) ~= "string" or not table.find(Looks.SLOTS, slot) then
		return false, "You can't wear that."
	end
	if id ~= nil then
		local def = type(id) == "string" and Looks.defs[id]
		if not def or def.class ~= classId or def.slot ~= slot then
			return false, "You can't wear that."
		end
		if not Wardrobe.owns(data, id) then
			return false, "You don't own that yet."
		end
	end
	data.wear[classId] = data.wear[classId] or {}
	data.wear[classId][slot] = id
	return true
end

-- Drops whatever is worn but not owned or no longer in the game.
function Closet.sanitize(data)
	local wear = {}
	for classId, worn in data.wear do
		for slot, id in if type(worn) == "table" then worn else {} do
			local kept =
				{ looks = data.looks, skins = data.skins, stats = data.stats, wins = data.wins, wear = wear }
			Closet.wear(kept, classId, slot, id)
		end
	end
	data.wear = wear
end

-- What the hero of this player looks like in a battle, as a copy.
function Closet.look(data)
	return table.clone(data.wear[data.class] or {})
end

return Closet
