-- Levels, talents and gear of the player's own heroes: how they grow and what a player may change.
-- Pure rules on saved data. The client only names a talent or an item, never a number.
local Shared = game:GetService("ReplicatedStorage").Shared
local Build = require(Shared.Build)
local Classes = require(Shared.config.Classes)
local Items = require(Shared.config.Items)
local Maps = require(Shared.config.Maps)
local Talents = require(Shared.config.Talents)

local Training = {}

local XP_WAVE, XP_WIN = 10, 50
local XP_DIFFICULTY = { Normal = 1, Hard = 1.5, Nightmare = 2 }
local XP_PER_MAP = 0.1 -- later maps teach more

-- What a hero has before the first battle.
local function buildOf(data, classId)
	local build = data.builds[classId]
	if not build then
		build = { xp = 0, talents = {} }
		data.builds[classId] = build
	end
	return build
end

local function addXp(data, classId, amount, sim)
	local map = table.find(Maps.ORDER, sim.mapId) or 1
	local factor = (XP_DIFFICULTY[sim.difficultyId] or 1) * (1 + XP_PER_MAP * (map - 1))
	local build = buildOf(data, classId)
	build.xp += math.floor(amount * factor + 0.5)
end

function Training.wave(data, classId, sim)
	addXp(data, classId, XP_WAVE, sim)
end

function Training.win(data, classId, sim)
	addXp(data, classId, XP_WIN, sim)
end

function Training.learn(data, classId, talentId)
	if not Classes.get(classId) or type(talentId) ~= "string" then
		return false, "Unknown talent."
	end
	local found = Talents.find[classId][talentId]
	if not found then
		return false, "Unknown talent."
	end
	if Build.points(data, classId) < 1 then
		return false, "No talent points left. Level up to get more."
	end
	if not Build.isOpen(data, classId, talentId) then
		return false, "Spend more points in this branch first."
	end
	local talents = buildOf(data, classId).talents
	if (talents[talentId] or 0) >= found.talent.max then
		return false, "This talent is complete."
	end
	talents[talentId] = (talents[talentId] or 0) + 1
	return true
end

function Training.forget(data, classId)
	if not Classes.get(classId) then
		return false, "Unknown hero."
	end
	buildOf(data, classId).talents = {}
	return true
end

-- itemId = nil takes it off.
function Training.equip(data, classId, slot, itemId)
	if not Classes.get(classId) or type(slot) ~= "string" or not table.find(Items.SLOTS, slot) then
		return false, "You can't wear that."
	end
	if itemId ~= nil then
		local def = type(itemId) == "string" and Items.defs[itemId]
		if not def or def.slot ~= slot or (def.class and def.class ~= classId) then
			return false, "You can't wear that."
		end
		if Build.itemLevel(data, itemId) < 1 then
			return false, "You don't have that yet."
		end
	end
	buildOf(data, classId)[slot] = itemId
	return true
end

-- One item for this hero. rng() returns a number in [0, 1). Returns what the result screen shows.
function Training.loot(data, classId, difficultyId, rng)
	local roll, rarity = rng() * 100, Items.RARITIES[1]
	for index, chance in Items.CHANCES[difficultyId] or Items.CHANCES.Normal do
		if roll < chance then
			rarity = Items.RARITIES[index]
			break
		end
		roll -= chance
	end
	local pool = {}
	for _, id in Items.ORDER do
		local def = Items.defs[id]
		if def.rarity == rarity and (not def.class or def.class == classId) then
			table.insert(pool, id)
		end
	end
	local id = pool[math.min(math.floor(rng() * #pool) + 1, #pool)]
	local level = Build.itemLevel(data, id)
	if level >= Items.MAX_LEVEL then
		local stars = Items.SPARE_STARS[rarity]
		data.stars += stars
		return { id = id, level = level, stars = stars }
	end
	data.items[id] = level + 1
	-- An empty slot is filled right away, so a new player sees what gear does.
	local slot = Items.defs[id].slot
	if not Build.worn(data, classId, slot) then
		buildOf(data, classId)[slot] = id
	end
	return { id = id, level = level + 1, isNew = level == 0 }
end

-- Repairs what an older version or a config change could leave behind. Too many points means: choose again.
function Training.sanitize(data)
	local items = {}
	for id, level in data.items or {} do
		if Items.defs[id] and type(level) == "number" and level >= 1 then
			items[id] = math.min(math.floor(level), Items.MAX_LEVEL)
		end
	end
	data.items = items
	local builds = {}
	for classId, old in data.builds or {} do
		if not Classes.get(classId) or type(old) ~= "table" then
			continue
		end
		local xp = tonumber(old.xp) or 0
		local build = { xp = if xp == xp then math.max(math.floor(xp), 0) else 0, talents = {} }
		builds[classId] = build
		for talentId, rank in if type(old.talents) == "table" then old.talents else {} do
			local found = Talents.find[classId][talentId]
			if found and type(rank) == "number" and rank >= 1 then
				build.talents[talentId] = math.min(math.floor(rank), found.talent.max)
			end
		end
		for _, slot in Items.SLOTS do
			build[slot] = old[slot]
		end
		local view = { builds = builds, items = items }
		for _, slot in Items.SLOTS do
			build[slot] = Build.worn(view, classId, slot)
		end
		local broken = Build.points(view, classId) < 0
		for talentId in build.talents do
			broken = broken or not Build.isOpen(view, classId, talentId)
		end
		if broken then
			build.talents = {}
		end
	end
	data.builds = builds
end

return Training
