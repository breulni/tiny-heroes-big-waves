-- The war road the monsters march over: a churned dirt verge, dark edge stones, worn cobbles down the middle and
-- broken kerb stones. A road whose gate is still shut gets an overgrown skin on top (see overgrow).
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)

local PathBuilder = {}

local block, drum = Props.block, Props.drum
local origin = CFrame.identity
local WIDTH = Maps.PATH_WIDTH
local KERB_OFFSET = WIDTH / 2 + 0.25

local function flat(part)
	part.CastShadow = false
	return part
end

-- Every stretch of road once, also where two paths share it. `firstWave` is the wave its first user opens.
-- A run also paves the corner at its end, unless another run already did.
local function runs(map)
	local seen, paved, list = {}, {}, {}
	for index, path in map.paths do
		local wave = map.opensAt and map.opensAt[index] or 1
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local key = `{a[1]},{a[2]}>{b[1]},{b[2]}`
			if not seen[key] then
				seen[key] = true
				local corner = `{b[1]},{b[2]}`
				table.insert(list, {
					a = Vector3.new(a[1], 0, a[2]),
					b = Vector3.new(b[1], 0, b[2]),
					path = index,
					wave = wave,
					first = i == 1,
					last = i + 1 == #path,
					corner = not paved[corner],
				})
				paved[corner] = true
			end
		end
	end
	return list
end

-- Where this run starts and ends for a road of the given width.
local function span(run, half)
	local length = (run.b - run.a).Magnitude
	-- the first run reaches back under the gate, the last one stops under the crystal plaza
	local from = if run.first then -5 else half
	local to = if run.last then length elseif run.corner then length + half else length - half
	return from, to
end

local function layer(parent, list, width, top, color, material)
	for _, run in list do
		local from, to = span(run, width / 2)
		local along = CFrame.lookAt(run.a, run.b)
		flat(block(parent, along, 0, top - 0.1, -(from + to) / 2, width, 0.2, to - from, color, material))
	end
end

-- Trampled patches that break the straight edge of the verge.
local function verge(parent, list, color, material, rng)
	local lift = 0
	for _, run in list do
		local along = CFrame.lookAt(run.a, run.b)
		local length = (run.b - run.a).Magnitude
		for t = rng:NextNumber(4, 9), length, 15 do
			lift = (lift + 1) % 4
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local spot = along * CFrame.new(side * rng:NextNumber(3, 4.4), 0, -t)
			flat(
				drum(
					parent,
					origin,
					spot.X,
					-0.035 + lift * 0.006,
					spot.Z,
					rng:NextNumber(7, 10.5),
					0.1,
					color,
					material
				)
			)
		end
	end
end

local function kerbs(parent, map, list, style, rng)
	local layout = Layout.new(map)
	local crystal = map.crystal
	local count = 0
	local function fits(p)
		if layout:pathDistance(p.X, p.Z) < KERB_OFFSET - 0.2 or layout:slotDistance(p.X, p.Z) < 4 then
			return false
		end
		if (p.X - crystal[1]) ^ 2 + (p.Z - crystal[2]) ^ 2 < 70 then
			return false
		end
		for _, path in map.paths do
			if (p.X - path[1][1]) ^ 2 + (p.Z - path[1][2]) ^ 2 < 90 then
				return false
			end
		end
		return true
	end
	for _, run in list do
		local along = CFrame.lookAt(run.a, run.b)
		local length = (run.b - run.a).Magnitude
		for _, side in { -1, 1 } do
			for t = rng:NextNumber(0, 5), length, 10 do
				local at = t + rng:NextNumber(-1.5, 1.5)
				local cf = along
					* CFrame.new(side * KERB_OFFSET, 0, -at)
					* CFrame.Angles(0, rng:NextNumber(-0.12, 0.12), side * rng:NextNumber(-0.16, 0.05))
				if fits(cf.Position) then
					count += 1
					local height = rng:NextNumber(0.5, 0.95)
					flat(
						block(
							parent,
							cf,
							0,
							height / 2 - 0.08,
							0,
							rng:NextNumber(0.9, 1.3),
							height,
							rng:NextNumber(2, 4.6),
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
	local rng = Random.new(31 + map.index)
	local list = runs(map)
	verge(parent, list, style.shoulder, style.shoulderMaterial, rng)
	layer(parent, list, WIDTH + 3, 0.09, style.shoulder, style.shoulderMaterial)
	layer(parent, list, WIDTH, 0.13, style.pathEdge, style.pathEdgeMaterial)
	layer(parent, list, WIDTH - 1.8, 0.17, style.path, style.pathMaterial)
	kerbs(parent, map, list, style, rng)
end

-- Soil and fallen stones over the part of a road only this path uses, so players see where the next attack
-- will come from and that nobody walks there yet. The cobbles keep showing through.
function PathBuilder.overgrow(parent, map, index, style)
	local rng = Random.new(400 + map.index * 10 + index)
	local soil = style.overgrowth or style.shoulder:Lerp(style.ground, 0.5)
	local list = runs(map)
	for _, run in list do
		if run.path == index and run.wave > 1 then
			local along = CFrame.lookAt(run.a, run.b)
			local from, to = span(run, WIDTH / 2)
			local film = block(
				parent,
				along,
				0,
				0.13,
				-(from + to) / 2,
				WIDTH,
				0.12,
				to - from,
				soil,
				style.shoulderMaterial
			)
			flat(film).Transparency = 0.3
			for t = from + rng:NextNumber(5, 8), to - 2, 11 do
				local cf = along
					* CFrame.new(rng:NextNumber(-2.6, 2.6), -0.3, -t)
					* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
				local size = rng:NextNumber(0.4, 0.75)
				if not Props.mesh(parent, style.sealRock or "Rubble", cf, size, false) then
					Props.rock(parent, cf, style.kerbAlt, size * 1.4, style.kerbMaterial)
				end
			end
		end
	end
end

return PathBuilder
