-- Builds one arena from config/Maps, centred on the origin with the ground surface at y = 0.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Landmarks = require(script.Parent.Landmarks)
local Layout = require(script.Parent.Layout)
local PathBuilder = require(script.Parent.PathBuilder)
local Props = require(script.Parent.Props)

local themes = {
	SunnyVillage = require(script.Parent.SunnyTheme),
	FrozenHarbor = require(script.Parent.FrozenTheme),
	VolcanoPath = require(script.Parent.VolcanoTheme),
	ShatteredCrown = require(script.Parent.CrownTheme),
}

local ArenaBuilder = {}

ArenaBuilder.MAX_PARTS = 900

local rgb = Color3.fromRGB
local block, drum = Props.block, Props.drum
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

local function buildSlots(model, ground, map, style)
	-- a darker apron under every pad lifts it off the ground, so free slots read at a glance
	for _, slot in map.slots do
		drum(ground, origin, slot[1], 0.01, slot[2], 7.6, 0.1, style.slotApron).CastShadow = false
	end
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
	local ground = folder(model, "GroundDetail")
	PathBuilder.build(pathFolder, map, style)
	buildSlots(model, ground, map, style)
	Landmarks.crystal(model, map.crystal[1], map.crystal[2], style)
	for index, path in map.paths do
		Landmarks.gate(model, path, index, style)
		Landmarks.runeCircle(pathFolder, path, style)
	end
	buildPlayerSpawn(model, theme.playerSpawn)

	local decor = folder(model, "Decor")
	theme.decorate({
		parent = decor,
		ground = ground,
		layout = layout,
		rng = Random.new(1000 + map.index),
		budget = ArenaBuilder.MAX_PARTS - ArenaBuilder.countParts(model) + ArenaBuilder.countParts(ground),
		countParts = ArenaBuilder.countParts,
	})

	model.WorldPivot = CFrame.new()
	return model
end

return ArenaBuilder
