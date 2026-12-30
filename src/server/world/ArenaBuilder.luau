-- Builds one arena from config/Maps, centred on the origin with the ground surface at y = 0.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)

local themes = {
	SunnyVillage = require(script.Parent.SunnyTheme),
	FrozenHarbor = require(script.Parent.FrozenTheme),
	VolcanoPath = require(script.Parent.VolcanoTheme),
}

local ArenaBuilder = {}

ArenaBuilder.MAX_PARTS = 450

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball
local origin = CFrame.identity

local function folder(parent, name, className)
	local instance = Instance.new(className or "Folder")
	instance.Name = name
	instance.Parent = parent
	return instance
end

local function solid(part)
	part.CanCollide = true
	part.CanQuery = true
	part.CastShadow = false
	return part
end

local function buildGround(model, style)
	-- far bigger than the arena so a high or wide camera never sees an edge
	local ground = solid(block(model, origin, 0, -2, -60, 600, 4, 460, style.ground, style.groundMaterial))
	ground.Name = "Ground"
end

local function strip(parent, x1, z1, x2, z2, width, top, color, material)
	local sx, sz = math.abs(x2 - x1), math.abs(z2 - z1)
	local part = block(
		parent,
		origin,
		(x1 + x2) / 2,
		top - 0.1,
		(z1 + z2) / 2,
		if sx > 0 then sx else width,
		0.2,
		if sz > 0 then sz else width,
		color,
		material
	)
	part.CastShadow = false
	return part
end

local function sign(v)
	return if v > 0 then 1 elseif v < 0 then -1 else 0
end

-- Straight runs stop short of the corners and every corner gets its own square, so nothing overlaps.
local function buildPathLayer(parent, map, width, top, color, material)
	local half = width / 2
	local corners, runs = {}, {}
	for _, path in map.paths do
		for i, point in path do
			local key = point[1] .. "," .. point[2]
			if i > 1 and i < #path and not corners[key] then
				corners[key] = true
				block(parent, origin, point[1], top - 0.1, point[2], width, 0.2, width, color, material).CastShadow =
					false
			end
			local nextPoint = path[i + 1]
			if nextPoint then
				local runKey = key .. ">" .. nextPoint[1] .. "," .. nextPoint[2]
				if not runs[runKey] then
					runs[runKey] = true
					local dx, dz = sign(nextPoint[1] - point[1]), sign(nextPoint[2] - point[2])
					-- the first run reaches back under the spawn gate, the last one forward under the crystal
					local startTrim = if i == 1 then -4 else half
					local endTrim = if i + 1 == #path then -half else half
					strip(
						parent,
						point[1] + dx * startTrim,
						point[2] + dz * startTrim,
						nextPoint[1] - dx * endTrim,
						nextPoint[2] - dz * endTrim,
						width,
						top,
						color,
						material
					)
				end
			end
		end
	end
end

local function buildSlots(model, map, style)
	local slots = folder(model, "Slots")
	for index, slot in map.slots do
		local pad = drum(slots, origin, slot[1], 0.15, slot[2], 6, 0.3, style.padRim, style.padRimMaterial)
		pad.Name = tostring(index)
		pad.CanQuery = true
		pad.CastShadow = false
		pad:SetAttribute("Slot", index)
		drum(pad, origin, slot[1], 0.27, slot[2], 4.4, 0.12, style.padTop, style.padTopMaterial).Name = "Top"
	end
end

local function buildCrystal(model, map, style)
	local crystal = folder(model, "Crystal", "Model")
	local x, z = map.crystal[1], map.crystal[2]
	local base = CFrame.new(x, 0, z)
	drum(crystal, base, 0, 0.35, 0, 8, 0.7, style.stone, Enum.Material.Slate).Name = "Base"
	drum(crystal, base, 0, 1.1, 0, 5.4, 0.9, style.stone:Lerp(rgb(255, 255, 255), 0.3))
	drum(crystal, base, 0, 1.65, 0, 4, 0.25, rgb(255, 208, 80), Enum.Material.Metal)
	for _, offset in { { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 } } do
		block(crystal, base, offset[1], 1.7, offset[2], 0.7, 2.4, 0.7, rgb(255, 208, 80), Enum.Material.Metal)
		ball(crystal, base, offset[1], 3.1, offset[2], 1, rgb(160, 235, 255), Enum.Material.Neon)
	end
	-- a cube balanced on one corner reads as a cut gem from every side
	local side = 3.5
	local gem = Props.part(
		crystal,
		Vector3.new(side, side, side),
		base
			* CFrame.new(0, 2 + side * math.sqrt(3) / 2, 0)
			* CFrame.Angles(math.rad(35.264), 0, math.rad(45)),
		rgb(70, 200, 255),
		Enum.Material.Neon
	)
	gem.Name = "Gem"
	gem.Transparency = 0.1
	local light = Instance.new("PointLight")
	light.Color = rgb(120, 220, 255)
	light.Range = 18
	light.Brightness = 1.5
	light.Parent = gem
	crystal.PrimaryPart = gem
end

local function buildGate(model, path, index, style)
	local gate = folder(model, "Spawn", "Model")
	gate:SetAttribute("Path", index)
	local start, nextPoint = path[1], path[2]
	local dx, dz = sign(nextPoint[1] - start[1]), sign(nextPoint[2] - start[2])
	-- local -Z points down the path
	local base = CFrame.lookAt(
		Vector3.new(start[1] - dx * 2, 0, start[2] - dz * 2),
		Vector3.new(start[1] + dx * 8, 0, start[2] + dz * 8)
	)
	for _, side in { -1, 1 } do
		local x = side * 5.6
		block(gate, base, x, 0.6, 0, 3, 1.2, 3.4, style.gateStone, style.gateMaterial)
		block(gate, base, x, 4.6, 0, 2.2, 6.8, 2.4, style.gateStone, style.gateMaterial)
		block(gate, base, x, 8.3, 0, 2.8, 0.7, 3, style.gateTrim)
		ball(gate, base, x, 9.4, 0, 1.6, style.gateGlow, Enum.Material.Neon)
		-- horns
		Props.part(
			gate,
			Vector3.new(0.7, 2.6, 0.7),
			base * CFrame.new(side * 4.3, 9.6, 0) * CFrame.Angles(0, 0, math.rad(side * 35)),
			style.gateTrim
		)
	end
	block(gate, base, 0, 8.3, 0, 9, 1.1, 1.6, style.gateStone, style.gateMaterial)
	ball(gate, base, 0, 9.4, -0.3, 2.2, style.gateTrim)
	for _, side in { -0.45, 0.45 } do
		ball(gate, base, side, 9.6, -1.25, 0.55, style.gateGlow, Enum.Material.Neon)
	end
	local portal = block(gate, base, 0, 3.9, 0.6, 9, 7.6, 0.3, style.gateGlow, Enum.Material.Neon)
	portal.Name = "Portal"
	portal.Transparency = 0.45
	portal.CastShadow = false
end

local function buildPlayerSpawn(model, position)
	local spawn = block(model, origin, position[1], 0.5, position[2], 4, 1, 4, rgb(255, 255, 255))
	spawn.Name = "PlayerSpawn"
	spawn.Transparency = 1
	spawn.CastShadow = false
end

function ArenaBuilder.countParts(model)
	local count = 0
	for _, instance in model:GetDescendants() do
		if instance:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

function ArenaBuilder.build(mapId)
	local map = assert(Maps.get(mapId), "unknown map")
	local theme = themes[mapId]
	local style = theme.style
	local model = Instance.new("Model")
	model.Name = mapId

	local layout = Layout.new(map)
	layout:reserve(map.crystal[1], map.crystal[2], 6)
	layout:reserve(theme.playerSpawn[1], theme.playerSpawn[2], 4)
	for _, path in map.paths do
		layout:reserve(path[1][1] - 2, path[1][2], 8)
	end

	buildGround(model, style)
	local pathFolder = folder(model, "Path")
	buildPathLayer(pathFolder, map, Maps.PATH_WIDTH, 0.08, style.pathEdge, style.pathEdgeMaterial)
	buildPathLayer(pathFolder, map, Maps.PATH_WIDTH - 1.6, 0.15, style.path, style.pathMaterial)
	buildSlots(model, map, style)
	buildCrystal(model, map, style)
	for index, path in map.paths do
		buildGate(model, path, index, style)
	end
	buildPlayerSpawn(model, theme.playerSpawn)

	local decor = folder(model, "Decor")
	local ground = folder(model, "GroundDetail")
	theme.decorate({
		parent = decor,
		ground = ground,
		layout = layout,
		rng = Random.new(1000 + map.index),
		budget = ArenaBuilder.MAX_PARTS - ArenaBuilder.countParts(model),
		countParts = ArenaBuilder.countParts,
	})

	model.WorldPivot = CFrame.new()
	return model
end

return ArenaBuilder
