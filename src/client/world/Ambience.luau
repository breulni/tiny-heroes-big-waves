-- Lighting and music per map.
local Lighting = game:GetService("Lighting")
local MapLighting = require(game:GetService("ReplicatedStorage").Shared.config.MapLighting)
local Sound = require(script.Parent.Sound)

local Ambience = {}

local function effect(class)
	local instance = Lighting:FindFirstChildOfClass(class)
	if not instance then
		instance = Instance.new(class)
		instance.Parent = Lighting
	end
	return instance
end

function Ambience.apply(place: string)
	local preset = MapLighting[place]
	if not preset then
		return
	end
	local function copy(instance, values)
		for key, value in values or {} do
			local ok, err = pcall(function()
				instance[key] = value
			end)
			if not ok then
				warn("lighting", key, err)
			end
		end
	end
	copy(Lighting, preset.Lighting)
	copy(effect("Atmosphere"), preset.Atmosphere)
	copy(effect("ColorCorrectionEffect"), preset.ColorCorrection)
	-- Depth of field blurs the overview camera.
	local blur = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if blur then
		blur.Enabled = false
	end
	Sound.music(place)
end

return Ambience
