-- The land around an arena, in Roblox terrain: a flat field where the fight is, with the road worn into it, and around
-- it rolling hills that climb to mountains. Everything that has to stay readable (road, pads, circles) lies at y = 0.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Terrain = require(game:GetService("ReplicatedStorage").Shared.Terrain)
local Layout = require(script.Parent.Layout)

local Land = {}

local CELL = 4
local DRAWN = 2.05 -- Roblox draws the ground this much higher than the occupancy says
local FLAT = -0.06 -- just under the stains and pads
local DEEP = -3 -- cells under the surface
local ABYSS = -15 -- the same for an island that hangs in the air
local SLAB = 16 -- columns per write, so the server never stands still for long
local EDGE = { side = 20, far = 26, near = 30 } -- flat ground between the playfield and the first hill
local SIZE = 236 -- studs of land outside the playfield

local function smooth(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

-- How far a point is inside the rim of a floating island, in studs; negative over the void.
local function inland(island, x, z)
	local dx = math.max(math.abs(x) - island.x + 26, 0)
	local dz = math.max((if z < 0 then -z - island.far else z - island.near) + 26, 0)
	return 26
		- math.sqrt(dx * dx + dz * dz)
		+ math.noise(x / 17, z / 17, 6.5) * 9
		+ math.noise(x / 7, z / 7, 3.5) * 4
end

-- The underside of that island: thin at the rim, rock that hangs down in the middle.
local function underside(island, x, z)
	local way = inland(island, x, z)
	local hang = math.abs(math.noise(x / 13, z / 13, 8.5)) * 26
	return -5 - (18 + hang) * smooth(way / 46)
end

-- How far outside the flat field a point is. The side of the camera stays low for longer.
local function outside(mapId, land, x, z)
	local halfX, halfZ = Maps.half(mapId)
	local dx = math.max(math.abs(x) - halfX - (land.side or EDGE.side), 0)
	local dz = if z < 0
		then math.max(-z - halfZ - (land.far or EDGE.far), 0)
		else math.max(z - halfZ - EDGE.near, 0) * 0.8
	return math.sqrt(dx * dx + dz * dz)
end

-- The rock under a high spot: steep and rough all round, with the slope the hero walks up. nil away from it.
local CLIFF = 2.6
local function knoll(mapId, layout, land, x, z)
	local map = Maps.defs[mapId]
	for _, hill in map.hills or {} do
		local away = math.sqrt((x - hill[1]) ^ 2 + (z - hill[2]) ^ 2)
		if away < Terrain.TOP + Terrain.SLOPE + 3 then
			-- the spots and the road next to it stay free
			for _, slot in map.slots do
				if
					(slot[1] ~= hill[1] or slot[2] ~= hill[2]) and (x - slot[1]) ^ 2 + (z - slot[2]) ^ 2 < 60
				then
					return FLAT
				end
			end
			if layout:pathDistance(x, z) < 6.2 then
				return FLAT
			end
			local rough = math.noise(x / 5, z / 5, (land.seed or 0) + 40)
			local edge = away - Terrain.TOP - 2 - rough * 1.4
			local side = (1 - smooth(edge / CLIFF)) * hill[4] - 0.3
			return math.max(side, Terrain.height(mapId, x, z) - 0.3, FLAT)
		end
	end
	return nil
end

-- style.land = { hills, peaks (studs), rough, seed, ground, dirt, road, verge, rock, top (materials), snow = height or nil,
--   side, far = how far the field stays flat there, flats(x, z) -> true where the flat ground is `flat` (sea ice, old paving),
--   island = { x, near, far }: no mountains but a rock in the air, west = another ground for the left half,
--   shelves = { { x, z, radius, height } } flat places between the hills for a landmark }
function Land.height(mapId, layout, land, x, z)
	if land.island then
		return if inland(land.island, x, z) > 0 then knoll(mapId, layout, land, x, z) or FLAT else -400
	end
	local away = outside(mapId, land, x, z)
	if away <= 0 then
		return knoll(mapId, layout, land, x, z) or FLAT
	end
	local seed = land.seed or 0
	local roll = math.noise(x / 46, z / 46, seed) * 0.6 + math.noise(x / 19, z / 19, seed + 5) * 0.18
	local hills = smooth(away / 46) * land.hills * (0.75 + roll)
	local ridge = 1 - math.abs(math.noise(x / 88, z / 88, seed + 9)) * 2.1
	local crag = math.noise(x / 27, z / 27, seed + 13) * 0.3 * (land.rough or 1)
	local peaks = smooth((away - 54) / 118) * land.peaks * math.max(0.28 + ridge * 0.62 + crag, 0.16)
	local height = FLAT + math.max(hills + peaks, 0)
	for _, shelf in land.shelves or {} do
		local far = math.sqrt((x - shelf[1]) ^ 2 + (z - shelf[2]) ^ 2)
		local share = 1 - smooth((far - shelf[3]) / (shelf[3] * 0.9 + 14))
		height += (shelf[4] - height) * share
	end
	return height
end

local function materialAt(mapId, layout, land, x, z, height, steep)
	if land.island and inland(land.island, x, z) < 5 then
		return land.rock
	end
	local seed = land.seed or 0
	if height > FLAT + 0.5 then
		if Terrain.height(mapId, x, z) > 0.5 then
			return land.dirt
		end
		if height < 12 and outside(mapId, land, x, z) <= 0 then
			return land.rock
		end
		if land.snow and height > land.snow + math.noise(x / 18, z / 18, seed) * 16 and steep < 1.5 then
			return land.top
		end
		local worn = math.noise(x / 24, z / 24, seed + 21)
		return if steep > 0.95 + worn * 0.5
			then land.rock
			elseif worn > 0.28 then land.vein or land.dirt
			else land.slope or land.ground
	end
	local wobble = math.noise(x / 9, z / 9, seed + 3)
	if land.flats and land.flats(x, z) then
		return land.flat
	end
	local road = layout:pathDistance(x, z)
	if road < 4.2 then
		return land.road
	elseif road < 6.4 + wobble * 3 then
		return land.verge
	elseif layout:slotDistance(x, z) < 4.6 + wobble * 1.6 then
		return land.dirt
	end
	if land.west and x < math.noise(x / 15, z / 15, 1.5) * 16 then
		return land.west
	end
	return if math.noise(x / 21, z / 21, seed + 31) > 0.24 then land.dirt else land.ground
end

-- Writes the land of this map around `origin` into the terrain. Yields now and then.
function Land.build(mapId, land, origin: Vector3)
	local terrain = workspace.Terrain
	local layout = Layout.new(Maps.defs[mapId])
	local halfX, halfZ = Maps.half(mapId)
	local island = land.island
	local reachX = math.ceil((if island then island.x + 16 else halfX + SIZE) / CELL) * CELL
	local reachZ = math.ceil((if island then math.max(island.near, island.far) + 16 else halfZ + SIZE) / CELL)
		* CELL
	local columnsZ = reachZ * 2 / CELL
	local deep = if island then ABYSS else DEEP
	local base = deep * CELL
	for fromX = -reachX, reachX - 1, SLAB * CELL do
		local width = math.min(SLAB, (reachX - fromX) / CELL)
		local heights, most = {}, 0
		for i = 0, width + 1 do
			heights[i] = table.create(columnsZ + 2, 0)
			for k = 0, columnsZ + 1 do
				local h =
					Land.height(mapId, layout, land, fromX + (i - 0.5) * CELL, -reachZ + (k - 0.5) * CELL)
				heights[i][k] = h
				most = math.max(most, h)
			end
		end
		local layers = math.ceil((most + 1) / CELL) - deep
		local materials, fill = table.create(width), table.create(width)
		for i = 1, width do
			local materialX, fillX = table.create(layers), table.create(layers)
			local paint = table.create(columnsZ)
			for k = 1, columnsZ do
				local h = heights[i][k]
				local steep = math.max(
					math.abs(heights[i + 1][k] - heights[i - 1][k]),
					math.abs(heights[i][k + 1] - heights[i][k - 1])
				) / (2 * CELL)
				paint[k] = materialAt(
					mapId,
					layout,
					land,
					fromX + (i - 0.5) * CELL,
					-reachZ + (k - 0.5) * CELL,
					h,
					steep
				)
			end
			for y = 1, layers do
				local low = base + (y - 1) * CELL
				local materialZ = table.create(columnsZ, Enum.Material.Air)
				local fillZ = table.create(columnsZ, 0)
				for k = 1, columnsZ do
					local share = math.clamp((heights[i][k] - DRAWN - low) / CELL, 0, 1)
					if island and share > 0 then
						local under = underside(island, fromX + (i - 0.5) * CELL, -reachZ + (k - 0.5) * CELL)
						share = math.min(share, math.clamp((low + CELL - under) / CELL, 0, 1))
					end
					if share > 0 then
						materialZ[k], fillZ[k] = paint[k], share
					end
				end
				materialX[y], fillX[y] = materialZ, fillZ
			end
			materials[i], fill[i] = materialX, fillX
		end
		local low = origin + Vector3.new(fromX, base, -reachZ)
		local region = Region3.new(low, low + Vector3.new(width, layers, columnsZ) * CELL)
		terrain:WriteVoxels(region, CELL, materials, fill)
		task.wait()
	end
end

function Land.clear(mapId, origin: Vector3)
	local halfX, halfZ = Maps.half(mapId)
	local size = Vector3.new((halfX + SIZE) * 2 + 16, 260, (halfZ + SIZE) * 2 + 16)
	workspace.Terrain:FillBlock(CFrame.new(origin + Vector3.new(0, 100, 0)), size, Enum.Material.Air)
end

return Land
