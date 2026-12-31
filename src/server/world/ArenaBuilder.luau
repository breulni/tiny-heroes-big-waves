-- Builds one arena from config/Maps, centred on the origin with the ground surface at y = 0.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Terrain = require(game:GetService("ReplicatedStorage").Shared.Terrain)
local Landmarks = require(script.Parent.Landmarks)
local Layout = require(script.Parent.Layout)
local PathBuilder = require(script.Parent.PathBuilder)
local Props = require(script.Parent.Props)
local Relief = require(script.Parent.Relief)

local themes = {
	SunnyVillage = require(script.Parent.SunnyTheme),
	FrozenHarbor = require(script.Parent.FrozenTheme),
	VolcanoPath = require(script.Parent.VolcanoTheme),
	ShatteredCrown = require(script.Parent.CrownTheme),
	BlackMire = require(script.Parent.MireTheme),
	SunTombs = require(script.Parent.TombTheme),
	AbyssGate = require(script.Parent.AbyssTheme),
}

local ArenaBuilder = {}

-- props and parts together, for a cheap phone. A bigger map has more pads and road, and gets more.
ArenaBuilder.MAX_PARTS = 350

function ArenaBuilder.maxParts(mapId)
	return math.floor(ArenaBuilder.MAX_PARTS * (Maps.half(mapId)) / Maps.HALF_X)
end

local rgb = Color3.fromRGB
local block, drum = Props.block, Props.drum
local origin = CFrame.identity
local PAD_RUNE = rgb(48, 106, 116)
local HIGH_RUNE = rgb(255, 176, 40)

local function folder(parent, name, className)
	local instance = Instance.new(className or "Folder")
	instance.Name = name
	instance.Parent = parent
	return instance
end

local function buildGround(model, style, scale)
	-- far bigger than the arena so a high or wide camera never sees an edge
	local ground = Props.solid(
		block(
			model,
			origin,
			0,
			-2,
			-60 * scale,
			600 * scale,
			4,
			460 * scale,
			style.ground,
			style.groundMaterial
		)
	)
	ground.Name = "Ground"
end

-- Low worn flagstones with a thin rune ring cut into them. They stay quiet: heroes stand on them, and the client
-- lights up the free ones while a player is placing.
local function buildSlots(model, mapId, map, style)
	local slots = folder(model, "Slots")
	-- darker than any hero, lighter than the ground
	local stone = style.padRim:Lerp(style.padTop, 0.3)
	for index, slot in map.slots do
		local x, z = slot[1], slot[2]
		local high = Terrain.isHigh(mapId, index)
		local y = Terrain.lift(mapId, index)
		local rune = if high then HIGH_RUNE else style.padRune or PAD_RUNE
		local pad = block(slots, origin, x, y + 0.05, z, 6.6, 0.36, 6.6, style.padRim, style.padRimMaterial)
		pad.Name = tostring(index)
		pad.CanQuery = true
		pad.CastShadow = false
		pad:SetAttribute("Slot", index)
		drum(pad, origin, x, y + 0.16, z, 5.2, 0.2, rune, Enum.Material.Neon).CastShadow = false
		local top = drum(pad, origin, x, y + 0.2, z, 4.84, 0.2, stone, style.padRimMaterial)
		top.Name = "Top"
		top.CastShadow = false
	end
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
	layout:reserve(map.crystal[1], map.crystal[2], 8)
	layout:reserve(theme.playerSpawn[1], theme.playerSpawn[2], 4)
	Relief.reserve(layout, map)
	for _, path in map.paths do
		layout:reserve(path[1][1], path[1][2], 9)
	end

	if theme.buildGround then
		theme.buildGround(model)
	else
		buildGround(model, style, (Maps.half(mapId)) / Maps.HALF_X)
	end
	local pathFolder = folder(model, "Path")
	local ground = folder(model, "GroundDetail")
	PathBuilder.build(pathFolder, map, style)
	buildSlots(model, mapId, map, style)
	Relief.build(model, ground, map, style)
	Landmarks.crystal(model, map.crystal[1], map.crystal[2], style)
	for index, path in map.paths do
		Landmarks.gate(model, path, index, style)
		if map.opensAt and map.opensAt[index] then
			PathBuilder.overgrow(Landmarks.seal(model, path, index, style), map, index, style)
		end
	end
	buildPlayerSpawn(model, theme.playerSpawn)

	local decor = folder(model, "Decor")
	theme.decorate({
		parent = decor,
		ground = ground,
		layout = layout,
		rng = Random.new(1000 + map.index),
		budget = ArenaBuilder.maxParts(mapId) - ArenaBuilder.countParts(model) + ArenaBuilder.countParts(
			ground
		),
		countParts = ArenaBuilder.countParts,
	})

	Relief.clear(decor, map)
	model.WorldPivot = CFrame.new()
	return model
end

return ArenaBuilder
