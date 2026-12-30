-- Decides which monsters a wave contains. Pure: the same input always gives the same wave.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)
local Monsters = require(Shared.config.Monsters)

local Waves = {}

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

-- Returns a list of { monster = id, path = index, at = seconds after wave start }
function Waves.build(mapId, wave)
	local map = Maps.defs[mapId]
	local names = map.monsters
	local kind = Waves.kind(mapId, wave)
	local count = math.min(8 + math.floor(wave * 0.8), 28)
	-- bigger maps get bigger hordes
	count = math.floor(count * (map.crowd or 1))
	if kind == "mini" then
		count = math.floor(count * 0.6)
	end
	if kind == "final" then
		count = math.floor(count * 0.5)
	end

	local open = Maps.openPaths(mapId, wave)
	local list = {}
	local spread = Balance.WAVE_SPREAD
	for i = 1, count do
		local monster = names.basic
		-- Repeating patterns keep waves readable: a fast rush every third wave, tanks from wave 4.
		local rush = wave >= 3 and wave % 3 == 0 and i % 2 == 0
		local stray = wave >= 6 and i % 5 == 0
		local heavy = wave >= 4 and i % 4 == 0
		local lateHeavy = wave >= 12 and i % 4 == 2
		if rush or stray then
			monster = names.fast
		elseif heavy or lateHeavy then
			monster = names.tank
		end
		table.insert(
			list,
			{ monster = monster, path = open[(i - 1) % #open + 1], at = (i - 1) * spread / count }
		)
	end
	if kind ~= "normal" then
		table.insert(list, {
			monster = if kind == "final" then names.final else names.mini,
			path = open[wave % #open + 1],
			at = if kind == "final" then 4 else 8,
		})
		-- Late endless waves bring more than one mini boss.
		if kind == "mini" and wave > Waves.total(mapId) then
			table.insert(list, { monster = names.mini, path = 1, at = 14 })
		end
	end
	table.sort(list, function(a, b)
		return a.at < b.at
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
