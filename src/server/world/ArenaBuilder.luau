-- Builds one arena from config/Maps, centred on the origin with the ground surface at y = 0.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Terrain = require(game:GetService("ReplicatedStorage").Shared.Terrain)
local Land = require(script.Parent.Land)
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
	if style.land then
		-- the terrain is what you see; this catches whoever arrives before it does
		ground.Transparency = 1
		ground.Position -= Vector3.new(0, 0.3, 0)
	end
end

-- A round worn flagstone with a thin rune ring cut into it. The ring is called Rune: the client lets it glow while
-- you build and keeps it dark while you fight.
local function buildSlots(model, mapId, map, style)
	local slots = folder(model, "Slots")
	-- darker than any hero, lighter than the ground
	local stone = style.padRim:Lerp(style.padTop, 0.3)
	for index, slot in map.slots do
		local x, z = slot[1], slot[2]
		local high = Terrain.isHigh(mapId, index)
		local y = Terrain.lift(mapId, index)
		local turn = CFrame.new(x, 0, z) * CFrame.Angles(0, index * 2.1, 0)
		local pad = drum(slots, turn, 0, y + 0.02, 0, 7, 0.36, style.padRim, style.padRimMaterial)
		pad.Name = tostring(index)
		pad.CanQuery = true
		pad.CastShadow = false
		pad:SetAttribute("Slot", index)
		local rune = drum(pad, turn, 0, y + 0.12, 0, 5.5, 0.24, rgb(0, 0, 0), Enum.Material.Neon)
		rune.Color = if high then HIGH_RUNE else style.padRune or PAD_RUNE
		rune.Name = "Rune"
		rune.CastShadow = false
		local top = drum(pad, turn, 0, y + 0.15, 0, 5.2, 0.24, stone, style.padRimMaterial)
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
	PathBuilder.build(pathFolder, map, style, style.land ~= nil)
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
	local land = style.land
	theme.decorate({
		parent = decor,
		ground = ground,
		layout = layout,
		forest = folder(model, "Forest"),
		half = { Maps.half(mapId) },
		rng = Random.new(1000 + map.index),
		budget = ArenaBuilder.maxParts(mapId) - ArenaBuilder.countParts(model) + ArenaBuilder.countParts(
			ground
		),
		countParts = ArenaBuilder.countParts,
		lift = function(x, z)
			return if land then Land.height(mapId, layout, land, x, z) else 0
		end,
	})

	Relief.clear(decor, map)
	model.WorldPivot = CFrame.new()
	return model
end

-- The terrain belongs to a place in the world, not to the model. Yields a few frames.
function ArenaBuilder.buildLand(mapId, at: Vector3)
	local land = themes[mapId].style.land
	if land then
		Land.build(mapId, land, at)
	end
end

function ArenaBuilder.clearLand(mapId, at: Vector3)
	if themes[mapId].style.land then
		Land.clear(mapId, at)
	end
end

return ArenaBuilder
