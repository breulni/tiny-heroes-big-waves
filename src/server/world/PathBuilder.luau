-- The road monsters walk on: a soft shoulder, the lane, a worn centre with footprints and raised kerb stones.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)

local PathBuilder = {}

local block, drum = Props.block, Props.drum
local origin = CFrame.identity
local KERB_OFFSET = Maps.PATH_WIDTH / 2 + 0.15
local KERB_STEP = 5.2

local function sign(v)
	return if v > 0 then 1 elseif v < 0 then -1 else 0
end

local function flat(part)
	part.CastShadow = false
	return part
end

-- Every stretch of road once, also where two paths share it.
local function runs(map)
	local seen, list = {}, {}
	for _, path in map.paths do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local key = `{a[1]},{a[2]}>{b[1]},{b[2]}`
			if not seen[key] then
				seen[key] = true
				table.insert(list, { a = a, b = b, first = i == 1, last = i + 1 == #path })
			end
		end
	end
	return list
end

-- Straight runs stop short of the corners and every corner gets its own square, so nothing overlaps.
local function layer(parent, map, width, top, color, material)
	local half = width / 2
	local corners = {}
	for _, path in map.paths do
		for i = 2, #path - 1 do
			local point = path[i]
			local key = point[1] .. "," .. point[2]
			if not corners[key] then
				corners[key] = true
				flat(block(parent, origin, point[1], top - 0.1, point[2], width, 0.2, width, color, material))
			end
		end
	end
	for _, run in runs(map) do
		local a, b = run.a, run.b
		local dx, dz = sign(b[1] - a[1]), sign(b[2] - a[2])
		-- the first run reaches back under the spawn gate, the last one forward under the crystal
		local startTrim = if run.first then -4 else half
		local endTrim = if run.last then -half else half
		local x1, z1 = a[1] + dx * startTrim, a[2] + dz * startTrim
		local x2, z2 = b[1] - dx * endTrim, b[2] - dz * endTrim
		flat(
			block(
				parent,
				origin,
				(x1 + x2) / 2,
				top - 0.1,
				(z1 + z2) / 2,
				if dx ~= 0 then math.abs(x2 - x1) else width,
				0.2,
				if dz ~= 0 then math.abs(z2 - z1) else width,
				color,
				material
			)
		)
	end
end

local function footprints(parent, map, color)
	local rng = Random.new(31 + map.index)
	for _, run in runs(map) do
		local a, b = Vector3.new(run.a[1], 0, run.a[2]), Vector3.new(run.b[1], 0, run.b[2])
		local along = CFrame.lookAt(a, b)
		local length = (b - a).Magnitude
		local side = 1
		for t = 4, length - 3, 7 do
			side = -side
			local spot = along * CFrame.new(side * 0.9 + rng:NextNumber(-0.3, 0.3), 0, -t)
			flat(drum(parent, origin, spot.X, 0.15, spot.Z, 1.1, 0.1, color))
		end
	end
end

local function kerbs(parent, map, style)
	local layout = Layout.new(map)
	local rng = Random.new(7 + map.index)
	local placed = {}
	local crystal = map.crystal
	local count = 0

	local function fits(p)
		if layout:pathDistance(p.X, p.Z) < KERB_OFFSET - 0.2 then
			return false
		end
		if (p.X - crystal[1]) ^ 2 + (p.Z - crystal[2]) ^ 2 < 36 then
			return false
		end
		for _, path in map.paths do
			if (p.X - path[1][1]) ^ 2 + (p.Z - path[1][2]) ^ 2 < 36 then
				return false
			end
		end
		for _, other in placed do
			if (p - other).Magnitude < 2.6 then
				return false
			end
		end
		return true
	end

	for _, run in runs(map) do
		local a, b = Vector3.new(run.a[1], 0, run.a[2]), Vector3.new(run.b[1], 0, run.b[2])
		local along = CFrame.lookAt(a, b)
		local length = (b - a).Magnitude
		local steps = math.max(1, math.floor((length + KERB_OFFSET * 2) / KERB_STEP + 0.5))
		for i = 0, steps do
			local t = -KERB_OFFSET + i * (length + KERB_OFFSET * 2) / steps
			for _, side in { -1, 1 } do
				local cf = along * CFrame.new(side * KERB_OFFSET, 0, -t)
				if fits(cf.Position) then
					table.insert(placed, cf.Position)
					count += 1
					local height = rng:NextNumber(0.55, 0.8)
					flat(
						block(
							parent,
							cf,
							0,
							height / 2,
							0,
							0.95,
							height,
							rng:NextNumber(3.5, 4.3),
							if count % 2 == 0 then style.kerb else style.kerbAlt,
							style.kerbMaterial
						)
					)
				end
			end
		end
	end
end

function PathBuilder.build(parent, map, style)
	local width = Maps.PATH_WIDTH
	layer(parent, map, width + 2.8, 0.08, style.shoulder, style.shoulderMaterial)
	layer(parent, map, width, 0.12, style.pathEdge, style.pathEdgeMaterial)
	layer(parent, map, width - 1.4, 0.16, style.path, style.pathMaterial)
	layer(parent, map, width - 4.4, 0.19, style.worn, style.pathMaterial)
	footprints(parent, map, style.print)
	kerbs(parent, map, style)
end

return PathBuilder
