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
	for i, run in list do
		local from, to = span(run, width / 2)
		local along = CFrame.lookAt(run.a, run.b)
		-- Neighbours overlap a little and every step is tiny: a taller edge catches the sun as a dotted white seam.
		from -= 0.1
		local y = top + i % 2 * 0.002 - 0.1
		flat(block(parent, along, 0, y, -(from + to) / 2, width, 0.2, to - from, color, material))
	end
end

-- Trampled patches that break the straight edge of the verge.
local function verge(parent, list, color, material, rng)
	local lift = 0
	for _, run in list do
		local along = CFrame.lookAt(run.a, run.b)
		local length = (run.b - run.a).Magnitude
		for t = rng:NextNumber(4, 12), length, 32 do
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

-- Two or three sunken stones between the corner posts, with gaps where the wars broke them away.
local function kerbs(parent, map, list, style, rng)
	local layout = Layout.new(map)
	local crystal = map.crystal
	local count = 0

	local function fits(p)
		if layout:pathDistance(p.X, p.Z) < KERB_OFFSET - 0.05 or layout:slotDistance(p.X, p.Z) < 4 then
			return false
		end
		if (p.X - crystal[1]) ^ 2 + (p.Z - crystal[2]) ^ 2 < 90 then
			return false
		end
		for _, path in map.paths do
			if (p.X - path[1][1]) ^ 2 + (p.Z - path[1][2]) ^ 2 < 90 then
				return false
			end
		end
		return true
	end

	local function stone(cf, width, length, height)
		count += 1
		local color = if count % 2 == 0 then style.kerb else style.kerbAlt
		-- well into the ground, so a tilted stone never shows its underside
		flat(
			block(parent, cf, 0, height / 2 - 0.5, 0, width, height + 0.6, length, color, style.kerbMaterial)
		)
	end

	local posts = {}
	for _, run in list do
		local forward = (run.b - run.a).Unit
		local right = forward:Cross(Vector3.yAxis)
		if not run.last then
			-- a square post on the inside and the outside of every bend closes the line
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					local p = run.b + (forward * z + right * x) * KERB_OFFSET
					local key = `{math.round(p.X)},{math.round(p.Z)}`
					local bend = layout:pathDistance(p.X, p.Z)
					local outer = bend > KERB_OFFSET + 0.5
					local inner = z < 0
						and layout:pathDistance((p + forward * 2).X, (p + forward * 2).Z)
							< KERB_OFFSET - 0.5
					if (outer or inner) and not posts[key] and fits(p) then
						posts[key] = true
						stone(CFrame.lookAlong(p, forward), 1.5, 1.5, 0.6)
					end
				end
			end
		end
		local along = CFrame.lookAt(run.a, run.b)
		local length = (run.b - run.a).Magnitude
		for _, side in { -1, 1 } do
			for t = rng:NextNumber(3, 7), length, 18 do
				local size = rng:NextNumber(3, 5)
				local cf = along * CFrame.new(side * KERB_OFFSET, 0, -t)
				local ends = cf.LookVector * (size / 2 + 0.6)
				if fits(cf.Position + ends) and fits(cf.Position - ends) then
					stone(
						cf * CFrame.Angles(0, 0, side * rng:NextNumber(-0.1, 0.04)),
						1,
						size,
						rng:NextNumber(0.35, 0.6)
					)
				end
			end
		end
	end
end

-- On terrain: a low kerb of worn stones, close together, so a road reads as one line from above. They go into `ground`,
-- next to the other details that do not count as scenery.
local function edgeStones(ground, map, list, style, rng)
	local layout = Layout.new(map)
	local crystal = map.crystal
	local count = 0
	for _, run in list do
		local along = CFrame.lookAt(run.a, run.b)
		local length = (run.b - run.a).Magnitude
		for _, side in { -1, 1 } do
			local t = -KERB_OFFSET -- past the bend, so the outer corner closes
			while t < length + KERB_OFFSET - 0.5 do
				local size = math.min(rng:NextNumber(1.7, 2.9), length + KERB_OFFSET + 0.5 - t)
				local cf = along
					* CFrame.new(side * (KERB_OFFSET + rng:NextNumber(0, 0.16)), 0, -(t + size / 2))
				local p = cf.Position
				local clear = layout:pathDistance(p.X, p.Z) > KERB_OFFSET - 0.1
					and layout:slotDistance(p.X, p.Z) > 4.4
					and (p.X - crystal[1]) ^ 2 + (p.Z - crystal[2]) ^ 2 > 110
				for _, path in map.paths do
					if (p.X - path[1][1]) ^ 2 + (p.Z - path[1][2]) ^ 2 < 90 then
						clear = false -- the gate stands here
					end
				end
				if clear and rng:NextNumber() < 0.94 then
					count += 1
					local stone = block(
						ground,
						cf
							* CFrame.Angles(
								rng:NextNumber(-0.05, 0.05),
								rng:NextNumber(-0.07, 0.07),
								side * rng:NextNumber(-0.12, 0.04)
							),
						0,
						0.02,
						0,
						rng:NextNumber(0.8, 1.05),
						rng:NextNumber(0.6, 0.9),
						size - 0.14,
						if count % 2 == 0 then style.kerb else style.kerbAlt,
						style.kerbMaterial
					)
					stone.Name = "Edge"
					flat(stone)
				end
				t += size
			end
		end
	end
end

-- The terrain draws the road by itself, unless it is marked as paved.
local function inLand(style)
	return style.land ~= nil and not style.land.paved
end

function PathBuilder.build(parent, ground, map, style)
	local rng = Random.new(31 + map.index)
	local list = runs(map)
	-- the terrain already shows the road, with its own worn edge
	if not inLand(style) then
		verge(parent, list, style.shoulder, style.shoulderMaterial, rng)
		layer(parent, list, WIDTH + 3, 0.075, style.shoulder, style.shoulderMaterial)
		layer(parent, list, WIDTH, 0.081, style.pathEdge, style.pathEdgeMaterial)
		layer(parent, list, WIDTH - 1.8, 0.087, style.path, style.pathMaterial)
		kerbs(parent, map, list, style, rng)
	else
		edgeStones(ground, map, list, style, rng)
	end
end

-- On terrain: soft dark blotches instead of a straight sheet.
local function shadow(parent, along, from, to)
	for t = from + 4, to, 9 do
		local sheet = Props.part(
			parent,
			Vector3.new(17, 0.05, 17),
			along * CFrame.new(0, 0.05 + t % 4 * 0.004, -t),
			Color3.new()
		)
		sheet.Transparency = 1
		flat(sheet)
		local decal = Instance.new("Decal")
		decal.Texture = Props.SCORCH
		decal.Face = Enum.NormalId.Top
		decal.Color3 = Color3.fromRGB(16, 13, 12)
		decal.Transparency = 0.15
		decal.Parent = sheet
	end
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
			if inLand(style) then
				shadow(parent, along, from, to)
			else
				local film = block(
					parent,
					along,
					0,
					0.06,
					-(from + to) / 2,
					WIDTH,
					0.12,
					to - from,
					soil,
					style.shoulderMaterial
				)
				flat(film).Transparency = 0.3
			end
			for t = from + rng:NextNumber(5, 8), to - 2, 30 do
				local cf = along
					* CFrame.new(rng:NextNumber(-2.6, 2.6), -0.3, -t)
					* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
				local size = rng:NextNumber(0.4, 0.75)
				if not (style.sealRock and Props.mesh(parent, style.sealRock, cf, size, false)) then
					Props.rock(parent, cf, style.kerbAlt, size * 1.5, style.kerbMaterial)
				end
			end
		end
	end
end

return PathBuilder
