-- Edit mode: builds one arena with its land and light, without playing. In the command bar or through the MCP server:
-- require(game.ServerStorage.Preview)("SunnyVillage")
return function(mapId: string)
	local ServerStorage = game:GetService("ServerStorage")
	local Lighting = game:GetService("Lighting")
	local world = game:GetService("ServerScriptService").Server.world
	local MapLighting = require(game:GetService("ReplicatedStorage").Shared.config.MapLighting)
	local old = workspace:FindFirstChild("Arena_Preview")
	if old then
		old:Destroy()
	end
	workspace.Terrain:Clear()
	local ArenaBuilder = require(world.ArenaBuilder)
	local arena = ArenaBuilder.build(mapId)
	arena.Name = "Arena_Preview"
	arena.Parent = workspace
	ArenaBuilder.buildLand(mapId, Vector3.zero)

	local preset = MapLighting[mapId]
	local function effect(class)
		local found = Lighting:FindFirstChildOfClass(class)
		if not found then
			found = Instance.new(class)
			found.Parent = Lighting
		end
		return found
	end
	local function copy(instance, values)
		for key, value in values or {} do
			instance[key] = value
		end
	end
	Lighting.ColorShift_Top = Color3.new()
	copy(Lighting, preset.Lighting)
	copy(effect("Atmosphere"), preset.Atmosphere)
	copy(effect("ColorCorrectionEffect"), preset.ColorCorrection)
	copy(effect("BloomEffect"), preset.Bloom)
	copy(effect("Sky"), preset.Sky)
	for name, color in preset.Land or {} do
		workspace.Terrain:SetMaterialColor((Enum.Material :: any)[name], color)
	end
	local forest = arena:FindFirstChild("Forest")
	return `{ArenaBuilder.countParts(arena)} parts, {if forest then #forest:GetChildren() else 0} trees`
end
