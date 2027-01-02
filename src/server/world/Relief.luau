-- Hills with a slope, and ground that does something to a hero. The numbers are in config/Maps, see shared/Terrain.
local Terrain = require(game:GetService("ReplicatedStorage").Shared.Terrain)
local Props = require(script.Parent.Props)

local Relief = {}

local rgb = Color3.fromRGB
local origin = CFrame.identity
local GOLD = rgb(255, 176, 40)

-- Base at the hill, looking down the slope.
local function base(hill)
	local angle = math.rad(hill[3])
	local at = Vector3.new(hill[1], 0, hill[2])
	return CFrame.lookAt(at, at + Vector3.new(math.cos(angle), 0, math.sin(angle)))
end

local function buildHill(parent, hill, style, rng)
	local cf = base(hill)
	local height, top = hill[4], Terrain.TOP
	local rock = style.gateStone:Lerp(style.stone, 0.5):Lerp(style.ground, 0.4)
	local material = style.gateMaterial or Enum.Material.Slate
	-- turned slabs make a rough rock with twelve corners; every one is a bit lower so their tops never fight
	local side = top * 1.79
	for i = 0, 2 do
		local shade = rock:Lerp(Color3.new(), i * 0.09)
		local tall = height - 0.12 - i * 0.03
		local slab = Props.part(
			parent,
			Vector3.new(side, tall + 1, side),
			cf * CFrame.new(0, tall / 2 - 0.5, 0) * CFrame.Angles(0, math.rad(i * 30), 0),
			shade,
			material
		)
		Props.solid(slab).CastShadow = i == 0
		if style.land then
			slab.Transparency = 1 -- the terrain draws the rock
		end
	end
	-- a line of gold light under the edge: this is a high place
	if not style.land then
		Props.drum(
			parent,
			origin,
			hill[1],
			height - 0.42,
			hill[2],
			top * 2.16,
			0.26,
			GOLD,
			Enum.Material.Neon
		).CastShadow =
			false
	end
	local cap = Props.drum(
		parent,
		origin,
		hill[1],
		if style.land then height / 2 - 0.5 else height - 0.15,
		hill[2],
		top * if style.land then 1.74 else 2.12,
		if style.land then height + 1 else 0.3,
		if style.land then style.stone else style.ground,
		if style.land then style.kerbMaterial else style.groundMaterial
	)
	Props.solid(cap)
	if style.land then
		-- a broader, older course of stone at the foot
		Props.drum(
			parent,
			origin,
			hill[1],
			height * 0.28,
			hill[2],
			top * 2,
			height * 0.56 + 1,
			style.stone:Lerp(Color3.new(), 0.25),
			style.kerbMaterial
		)
	end
	-- the slope starts inside the rock, so no edge can stop a hero
	local long = Terrain.SLOPE + 1
	local rise = height * long / Terrain.SLOPE
	local slope = Props.wedge(
		parent,
		Vector3.new(Terrain.SLOPE_WIDTH, rise, long),
		cf * CFrame.new(0, rise / 2 - 0.02, -(top - 1 + long / 2)),
		style.shoulder or style.pathEdge,
		style.shoulderMaterial or material
	)
	Props.solid(slope)
	if style.land then
		slope.Transparency = 1
		return
	end
	-- rock of the arena itself leans against the cliff, never on the slope
	for i, turn in { 85, 135, 180, 225, 275 } do
		local at = cf * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(0, 0, -top * 1.08)
		if style.hillRock and i % 2 == 1 then
			Props.mesh(parent, style.hillRock, Props.at(at.X, at.Z, turn * 3), 0.62 * height / 6, true)
		else
			local size = rng:NextNumber(2.6, 3.8)
			local tall = height * rng:NextNumber(0.55, 0.85)
			local lean = CFrame.Angles(math.rad(-12), i * 1.3, math.rad(6))
			local boulder = CFrame.new(at.Position) * CFrame.new(0, tall / 2 - 0.4, 0) * at.Rotation * lean
			Props.part(
				parent,
				Vector3.new(size, tall, size),
				boulder,
				rock:Lerp(Color3.new(), 0.14),
				material
			)
		end
	end
end

-- Pools and rivers belong to the theme of the arena; ice and quicksand look the same everywhere.
local ZONES = {}

function ZONES.ice(parent, x, z, radius)
	for i, s in { { 0, 0, 2 }, { 0.45, 0.35, 1.3 }, { -0.5, 0.2, 1.2 }, { 0.1, -0.5, 1.25 } } do
		local y = 0.018 + i * 0.004 - 0.05
		local at = Vector3.new(x + s[1] * radius, y, z + s[2] * radius)
		local color = rgb(126, 176, 206):Lerp(rgb(170, 214, 236), i / 5)
		local sheet =
			Props.drum(parent, origin, at.X, at.Y, at.Z, radius * s[3], 0.1, color, Enum.Material.Ice)
		sheet.CastShadow = false
		sheet.Reflectance = 0.1
	end
end

function ZONES.sand(parent, x, z, radius)
	for i, share in { 2, 1.5, 1, 0.5 } do
		local color = rgb(170, 122, 70):Lerp(rgb(78, 48, 26), i / 4)
		local ring = Props.drum(
			parent,
			origin,
			x + i * 0.3,
			0.016 + i * 0.006 - 0.05,
			z + i * 0.2,
			radius * share,
			0.1,
			color,
			Enum.Material.Sand
		)
		ring.CastShadow = false
	end
end

function Relief.build(model, ground, map, style)
	local folder = Instance.new("Folder")
	folder.Name = "Relief"
	folder.Parent = model
	local rng = Random.new(70 + map.index)
	for _, hill in map.hills or {} do
		buildHill(folder, hill, style, rng)
	end
	for _, zone in map.zones or {} do
		local build = ZONES[zone[1]]
		if build then
			build(ground, zone[2], zone[3], zone[4])
		end
	end
end

local function slopeSpots(hill)
	local cf, list = base(hill), {}
	for _, along in { 3, Terrain.SLOPE, Terrain.SLOPE + 3 } do
		table.insert(list, (cf * CFrame.new(0, 0, -(Terrain.TOP + along))).Position)
	end
	return list
end

function Relief.reserve(layout, map)
	for _, hill in map.hills or {} do
		layout:reserve(hill[1], hill[2], Terrain.TOP + 1)
		for _, spot in slopeSpots(hill) do
			layout:reserve(spot.X, spot.Z, Terrain.SLOPE_WIDTH / 2)
		end
	end
end

-- Takes away the props that a theme put where a hill or its slope is now.
function Relief.clear(decor, map)
	for _, prop in decor:GetChildren() do
		if not prop:IsA("Model") then
			continue
		end
		local size = prop:GetExtentsSize()
		local reach = math.min(size.X, size.Z) * 0.3
		local at = prop:GetPivot().Position
		for _, hill in map.hills or {} do
			local near = math.sqrt((at.X - hill[1]) ^ 2 + (at.Z - hill[2]) ^ 2) < Terrain.TOP + reach
			for _, spot in slopeSpots(hill) do
				near = near or math.sqrt((at.X - spot.X) ^ 2 + (at.Z - spot.Z) ^ 2) < 2.5 + reach
			end
			if near and size.Magnitude < 60 then
				prop:Destroy()
				break
			end
		end
	end
end

return Relief
