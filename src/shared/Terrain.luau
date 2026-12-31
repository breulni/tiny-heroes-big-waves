-- What the ground does: hills give defenders and archers a longer reach, lava burns, ice is fast, mud is slow.
-- The server decides with it, the client draws with it and the arena builder builds it. Pure numbers.
--   map.hills = { x, z, direction of the slope in degrees, height }, each under a spot of the same map. A high one
--   needs some distance to the road, or it hides the monsters behind it.
--   map.zones = { kind, x, z, radius }
--   map.rivers = { kind, points { x, z, tangentX, tangentZ, width } }
local Maps = require(script.Parent.config.Maps)
local Rifts = require(script.Parent.config.Rifts)

local Terrain = {}

Terrain.TOP = 4.9 -- radius of the flat top
Terrain.SLOPE = 8.5 -- studs from the edge of the top to the ground
Terrain.SLOPE_WIDTH = 5.6
Terrain.RANGE = 1.25

-- hurt = health per second, speed = factor
Terrain.KINDS = {
	lava = { hurt = 26, text = "Lava! Get out, it burns your hero" },
	rift = { hurt = 16, text = "The rifts drain your hero" },
	ice = { speed = 1.35, text = "Ice: your hero slides along faster" },
	mud = { speed = 0.7, text = "Deep water slows your hero" },
	sand = { speed = 0.65, text = "Quicksand! It slows your hero" },
}

local function toSegment(x, z, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local length = dx * dx + dz * dz
	local t = if length > 0 then math.clamp(((x - ax) * dx + (z - az) * dz) / length, 0, 1) else 0
	return math.sqrt((x - ax - t * dx) ^ 2 + (z - az - t * dz) ^ 2), t
end

-- The curve a Beam draws between two points with these tangents.
local function curve(kind, a, b, into)
	local steps, lastX, lastZ, lastWidth = 14, a[1], a[2], a[5]
	for i = 1, steps do
		local t = i / steps
		local s = 1 - t
		local x = s ^ 3 * a[1] + 3 * s * s * t * (a[1] + a[3]) + 3 * s * t * t * (b[1] - b[3]) + t ^ 3 * b[1]
		local z = s ^ 3 * a[2] + 3 * s * s * t * (a[2] + a[4]) + 3 * s * t * t * (b[2] - b[4]) + t ^ 3 * b[2]
		local width = a[5] + (b[5] - a[5]) * t
		table.insert(into, { kind, lastX, lastZ, lastWidth, x, z, width })
		lastX, lastZ, lastWidth = x, z, width
	end
end

-- { kind, x, z, width, x, z, width } per piece of a river or crack
local streams, lifts = {}, {}
for mapId, map in Maps.defs do
	local list = {}
	for _, river in map.rivers or {} do
		for i = 1, #river[2] - 1 do
			curve(river[1], river[2][i], river[2][i + 1], list)
		end
	end
	for _, rift in Rifts[mapId] or {} do
		local from, to, points = rift[2] * Rifts.THIN, rift[3] * Rifts.THIN, rift[4]
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local wa = from + (to - from) * (i - 1) / (#points - 1)
			local wb = from + (to - from) * i / (#points - 1)
			table.insert(list, { "rift", a[1], a[2], wa, b[1], b[2], wb })
		end
	end
	streams[mapId] = list
	lifts[mapId] = {}
	for index, slot in map.slots do
		for _, hill in map.hills or {} do
			if hill[1] == slot[1] and hill[2] == slot[2] then
				lifts[mapId][index] = hill[4]
			end
		end
	end
end

function Terrain.isHigh(mapId, slotIndex): boolean
	return lifts[mapId][slotIndex] ~= nil
end

-- Height of the spot itself.
function Terrain.lift(mapId, slotIndex): number
	return lifts[mapId][slotIndex] or 0
end

-- On the flat top of a hill, not on its slope.
function Terrain.onTop(mapId, x, z): boolean
	for _, hill in Maps.defs[mapId].hills or {} do
		if (x - hill[1]) ^ 2 + (z - hill[2]) ^ 2 <= Terrain.TOP * Terrain.TOP then
			return true
		end
	end
	return false
end

-- Height of the ground at a spot of the arena.
function Terrain.height(mapId, x, z): number
	for _, hill in Maps.defs[mapId].hills or {} do
		local dx, dz = x - hill[1], z - hill[2]
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance <= Terrain.TOP then
			return hill[4]
		elseif distance < Terrain.TOP + Terrain.SLOPE + 1 then
			local angle = math.rad(hill[3])
			local along = dx * math.cos(angle) + dz * math.sin(angle)
			local beside = math.abs(dx * math.sin(angle) - dz * math.cos(angle))
			if along > 0 and beside <= Terrain.SLOPE_WIDTH / 2 then
				return math.clamp(1 - (along - Terrain.TOP) / Terrain.SLOPE, 0, 1) * hill[4]
			end
		end
	end
	return 0
end

-- Kind of ground, or nil where it does nothing. The road is a bridge over everything.
function Terrain.at(mapId, x, z): string?
	local map, found = Maps.defs[mapId], nil
	for _, zone in map.zones or {} do
		if (x - zone[2]) ^ 2 + (z - zone[3]) ^ 2 <= zone[4] * zone[4] then
			found = zone[1]
			break
		end
	end
	for _, s in if found then {} else streams[mapId] do
		local distance, t = toSegment(x, z, s[2], s[3], s[5], s[6])
		if distance <= (s[4] + (s[7] - s[4]) * t) / 2 then
			found = s[1]
			break
		end
	end
	if not found or Terrain.height(mapId, x, z) > 0 then
		return nil
	end
	for _, path in map.paths do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			if (toSegment(x, z, a[1], a[2], b[1], b[2])) <= Maps.PATH_WIDTH / 2 + 0.5 then
				return nil
			end
		end
	end
	return found
end

function Terrain.speed(mapId, x, z): number
	local kind = Terrain.at(mapId, x, z)
	return kind and Terrain.KINDS[kind].speed or 1
end

return Terrain
