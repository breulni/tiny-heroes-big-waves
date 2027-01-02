-- Decides which monsters a wave contains. Pure: the same input always gives the same wave.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)
local Monsters = require(Shared.config.Monsters)
local WaveKinds = require(Shared.config.WaveKinds)

local Waves = {}

local MOST = 40 -- monsters in one wave, without bosses
local WINDOW = 3 -- in every so many waves there is one for the hero and one for the defenders
local LOOK_AHEAD = WINDOW + 2 -- a boss wave and a mini boss can follow each other, and both are fixed
local QUIET = 2 -- waves at the start of a run that are a plain horde

function Waves.total(mapId)
	return Maps.defs[mapId].waves or Balance.WAVES
end

function Waves.kind(mapId, wave)
	if wave % Waves.total(mapId) == 0 then
		return "final"
	end
	if wave % Balance.MINI_BOSS_EVERY == 0 then
		return "mini"
	end
	return "normal"
end

-- 1 in the first waves and for the final boss, growing to Balance.PRESSURE in between.
local function pressure(mapId, wave)
	if Waves.kind(mapId, wave) == "final" then
		return 1
	end
	local span = Balance.PRESSURE_FULL_WAVE - Balance.PRESSURE_FROM_WAVE
	local share = math.clamp((wave - Balance.PRESSURE_FROM_WAVE) / span, 0, 1)
	return 1 + (Balance.PRESSURE - 1) * share
end

function Waves.baseHp(mapId, difficultyId, wave, playerCount)
	local map = Maps.defs[mapId]
	return Balance.BASE_HP
		* Balance.HP_GROWTH ^ (wave - 1)
		* pressure(mapId, wave)
		* Difficulties.defs[difficultyId].hp
		* map.hpScale
		* (map.tune and map.tune[difficultyId] or 1)
		* (1 + Balance.COOP_HP_PER_PLAYER * (math.max(playerCount, 1) - 1))
end

-- Character -----------------------------------------------------------------------------------

-- "free" waves have no clear winner: a horde or a pincer.
local ROLES = { "defenders", "hero", "free" }

-- role of every wave so far per map. Only ever depends on the map, so it can be kept.
local rhythms = {}

local function fixedRole(mapId, wave)
	local kind = Waves.kind(mapId, wave)
	return if kind == "mini" then "hero" elseif kind == "final" or wave <= QUIET then "free" else nil
end

-- Can the waves from here on keep the promise, when these were the last ones for the defenders and for the hero?
local function fits(mapId, wave, last, role, depth)
	local after = { defenders = last.defenders, hero = last.hero }
	after[role] = wave
	for _, needed in { "defenders", "hero" } do
		if wave - after[needed] >= WINDOW then
			return false
		end
	end
	if depth == 0 then
		return true
	end
	local fixed = fixedRole(mapId, wave + 1)
	for _, nextRole in if fixed then { fixed } else ROLES do
		if fits(mapId, wave + 1, after, nextRole, depth - 1) then
			return true
		end
	end
	return false
end

-- Each role comes back in turn: the one that stayed away longest goes first, as long as the promise holds.
local function rhythm(mapId, wave)
	local known = rhythms[mapId]
	if not known then
		known = { roles = {}, last = { defenders = QUIET - 1, hero = QUIET - 1, free = QUIET } }
		rhythms[mapId] = known
	end
	for index = #known.roles + 1, wave do
		local role = fixedRole(mapId, index)
		if not role then
			local order = table.clone(ROLES)
			table.sort(order, function(a, b)
				if known.last[a] ~= known.last[b] then
					return known.last[a] < known.last[b]
				end
				return table.find(ROLES, a) < table.find(ROLES, b)
			end)
			role = order[1]
			for _, option in order do
				if fits(mapId, index, known.last, option, LOOK_AHEAD) then
					role = option
					break
				end
			end
		end
		known.roles[index] = role
		if index > QUIET then
			known.last[role] = index
		end
	end
	return known.roles
end

-- How many waves with this role came before this one.
local function nth(roles, wave, role)
	local count = 0
	for index = QUIET + 1, wave do
		count += if roles[index] == role then 1 else 0
	end
	return count
end

-- Id of config/WaveKinds.
function Waves.character(mapId, wave)
	local kind = Waves.kind(mapId, wave)
	if kind ~= "normal" then
		return kind
	end
	if wave <= QUIET then
		return "horde"
	end
	local roles = rhythm(mapId, wave)
	local role = roles[wave]
	if role == "hero" then
		return "wall"
	elseif role == "defenders" then
		local flies = Monsters[Maps.defs[mapId].monsters.fast].flying
		return if flies and nth(roles, wave, role) % 2 == 0 then "wings" else "rush"
	end
	return if #Maps.openPaths(mapId, wave) >= 2 and nth(roles, wave, role) % 2 == 1 then "pincer" else "horde"
end

-- Contents ------------------------------------------------------------------------------------

local function escortCount(mapId, wave)
	local count = math.min(8 + math.floor(wave * 0.8), 28)
	-- bigger maps get bigger hordes
	count = math.floor(count * (Maps.defs[mapId].crowd or 1))
	local kind = Waves.kind(mapId, wave)
	return if kind == "mini"
		then math.floor(count * 0.6)
		elseif kind == "final" then math.floor(count * 0.5)
		else count
end

-- The ordinary mix: some runners from wave 6, brutes from wave 4. rushes = half of every third wave runs.
local function mixed(names, wave, i, rushes)
	local rush = rushes and wave >= 3 and wave % 3 == 0 and i % 2 == 0
	local stray = wave >= 6 and i % 5 == 0
	local heavy = wave >= 4 and i % 4 == 0
	local lateHeavy = wave >= 12 and i % 4 == 2
	return if rush or stray then names.fast elseif heavy or lateHeavy then names.tank else names.basic
end

-- Health and coins of a wave without a character. Every other wave brings about as much, so a character changes how
-- a wave has to be beaten and not how strong it is or what it pays.
local function budget(mapId, wave)
	local names, health, bounty = Maps.defs[mapId].monsters, 0, 0
	for i = 1, escortCount(mapId, wave) do
		local def = Monsters[mixed(names, wave, i, true)]
		health += def.hp
		bounty += def.bounty
	end
	return health, bounty
end

-- `many` open gates: the one that opens with this wave first, otherwise another one every wave.
local function gates(mapId, wave, many)
	local open, first = Maps.openPaths(mapId, wave), nil
	for index, path in open do
		if wave > 1 and Maps.defs[mapId].opensAt and Maps.defs[mapId].opensAt[path] == wave then
			first = index
		end
	end
	first = first or wave % #open + 1
	local list = {}
	for i = 1, math.min(many, #open) do
		list[i] = open[(first + i - 2) % #open + 1]
	end
	return list
end

local builders = {}

function builders.horde(mapId, wave, count, spread)
	local open, names, list = Maps.openPaths(mapId, wave), Maps.defs[mapId].monsters, {}
	for i = 1, count do
		table.insert(list, {
			monster = mixed(names, wave, i),
			path = open[(i - 1) % #open + 1],
			at = (i - 1) * spread / count,
		})
	end
	return list
end
builders.final = builders.horde
builders.mini = builders.horde

-- Almost only runners, close together.
function builders.rush(mapId, wave, count, spread)
	local open, names, list = Maps.openPaths(mapId, wave), Maps.defs[mapId].monsters, {}
	count = math.min(math.floor(count * 1.2), MOST)
	for i = 1, count do
		table.insert(list, {
			monster = if i % 6 == 0 then names.basic else names.fast,
			path = open[(i - 1) % #open + 1],
			at = (i - 1) * spread / count,
		})
	end
	return list
end

local ROW = 5 -- studs between two brutes of a closed row

-- A closed row of brutes with a shield in front, the rest behind them.
function builders.wall(mapId, wave, count, spread)
	local names, list = Maps.defs[mapId].monsters, {}
	local sides = gates(mapId, wave, 2)
	local brutes = math.max(math.floor(count * 0.3), 3)
	local behind = 4 + brutes / #sides * ROW / Monsters[names.tank].speed
	for i = 1, count do
		local path = sides[(i - 1) % #sides + 1]
		if i <= brutes then
			local row = (i - 1) // #sides
			table.insert(list, {
				monster = names.tank,
				path = path,
				at = row * ROW / Monsters[names.tank].speed,
				brace = true,
			})
		else
			local share = (i - brutes - 1) / math.max(count - brutes, 1)
			table.insert(list, { monster = names.basic, path = path, at = behind + share * (spread - 4) })
		end
	end
	return list
end

local MEET = 80 -- studs down the road where the fliers are above the brute they belong to

-- Groups of a brute with fliers that catch up with it.
function builders.wings(mapId, wave, count, spread)
	local open, names, list = Maps.openPaths(mapId, wave), Maps.defs[mapId].monsters, {}
	local brute, flier = Monsters[names.tank], Monsters[names.fast]
	local late = MEET * (1 / brute.speed - 1 / flier.speed)
	local size = 5
	for i = 1, count do
		local group, place = (i - 1) // size, (i - 1) % size
		local at = group * spread / math.ceil(count / size)
		table.insert(list, {
			monster = if place == 0 then names.tank else names.fast,
			path = open[group % #open + 1],
			at = if place == 0 then at else at + late + (place - 2.5) * 0.25,
		})
	end
	return list
end

-- Two gates at the same time, half of it now and half of it later.
function builders.pincer(mapId, wave, count, spread)
	local names, list = Maps.defs[mapId].monsters, {}
	local sides = gates(mapId, wave, 2)
	local push = math.ceil(count / 2)
	for i = 1, count do
		local second = i > push
		table.insert(list, {
			monster = mixed(names, wave, i),
			path = sides[(i - 1) % #sides + 1],
			at = (if second then spread * 0.75 else 0) + (i - 1) % push * 0.35,
		})
	end
	return list
end

-- Makes the whole list as strong and as rich as an ordinary wave of this number.
local function level(mapId, wave, list, share)
	local health, bounty = budget(mapId, wave)
	local ownHealth, ownBounty = 0, 0
	for _, entry in list do
		ownHealth += Monsters[entry.monster].hp
		ownBounty += Monsters[entry.monster].bounty
	end
	for _, entry in list do
		entry.health = health * share / ownHealth
		entry.worth = bounty / ownBounty
	end
end

-- Returns a list of { monster = id, path = index, at = seconds after wave start, health, worth = factors on the
-- health and the coins of that monster, brace = true with a shield of the wall }
function Waves.build(mapId, wave)
	local map = Maps.defs[mapId]
	local kind, character = Waves.kind(mapId, wave), Waves.character(mapId, wave)
	local def = WaveKinds.defs[character]
	local list = builders[character](
		mapId,
		wave,
		math.min(escortCount(mapId, wave), MOST),
		def.spread or Balance.WAVE_SPREAD
	)
	level(mapId, wave, list, def.health)
	if kind ~= "normal" then
		local open = Maps.openPaths(mapId, wave)
		table.insert(list, {
			monster = if kind == "final" then map.monsters.final else map.monsters.mini,
			path = open[wave % #open + 1],
			at = if kind == "final" then 4 else 8,
		})
		-- Late endless waves bring more than one mini boss.
		if kind == "mini" and wave > Waves.total(mapId) then
			table.insert(list, { monster = map.monsters.mini, path = 1, at = 14 })
		end
	end
	for i, entry in list do
		entry.order = i
	end
	table.sort(list, function(a, b)
		return if a.at ~= b.at then a.at < b.at else a.order < b.order
	end)
	return list
end

-- What the wave is made of, strongest first, for the preview in the interface.
function Waves.preview(mapId, wave)
	local counts, list = {}, {}
	for _, entry in Waves.build(mapId, wave) do
		counts[entry.monster] = (counts[entry.monster] or 0) + 1
	end
	for monster, count in counts do
		table.insert(list, { monster = monster, count = count })
	end
	table.sort(list, function(a, b)
		local ha, hb = Monsters[a.monster].hp, Monsters[b.monster].hp
		return if ha ~= hb then ha > hb else a.monster < b.monster
	end)
	return list
end

return Waves
