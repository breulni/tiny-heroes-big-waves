-- Decides which monsters a wave contains. Pure: the same input always gives the same wave.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)

local Waves = {}

function Waves.kind(wave)
	if wave % Balance.WAVES == 0 then
		return "final"
	end
	if wave % Balance.MINI_BOSS_EVERY == 0 then
		return "mini"
	end
	return "normal"
end

-- 1 in the first waves and for the final boss, growing to Balance.PRESSURE in between.
local function pressure(wave)
	if Waves.kind(wave) == "final" then
		return 1
	end
	local span = Balance.PRESSURE_FULL_WAVE - Balance.PRESSURE_FROM_WAVE
	local share = math.clamp((wave - Balance.PRESSURE_FROM_WAVE) / span, 0, 1)
	return 1 + (Balance.PRESSURE - 1) * share
end

function Waves.baseHp(mapId, difficultyId, wave, playerCount)
	return Balance.BASE_HP
		* Balance.HP_GROWTH ^ (wave - 1)
		* pressure(wave)
		* Difficulties.defs[difficultyId].hp
		* Maps.defs[mapId].hpScale
		* (1 + Balance.COOP_HP_PER_PLAYER * (math.max(playerCount, 1) - 1))
end

-- Returns a list of { monster = id, path = index, at = seconds after wave start }
function Waves.build(mapId, wave)
	local map = Maps.defs[mapId]
	local names = map.monsters
	local kind = Waves.kind(wave)
	local count = math.min(8 + math.floor(wave * 0.8), 28)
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
		if kind == "mini" and wave > Balance.WAVES then
			table.insert(list, { monster = names.mini, path = 1, at = 14 })
		end
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	return list
end

return Waves
