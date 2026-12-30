-- Lighting per map and for the lobby. The keys are Roblox property names, so the client can copy them over:
-- Lighting -> Lighting, Atmosphere -> Atmosphere, ColorCorrection -> ColorCorrectionEffect, Bloom -> BloomEffect.
local c = Color3.fromRGB

local function preset(lighting, atmosphere, colour, bloom)
	lighting.GeographicLatitude = 25
	return {
		Lighting = lighting,
		Atmosphere = atmosphere,
		ColorCorrection = colour,
		Bloom = bloom,
	}
end

local function grade(tint, saturation, contrast, brightness)
	return { TintColor = tint, Saturation = saturation, Contrast = contrast, Brightness = brightness }
end

-- A high threshold keeps the glow to neon, so monsters and pads stay crisp.
local function bloom(intensity, threshold)
	return { Intensity = intensity, Size = 18, Threshold = threshold }
end

return {
	-- Blue evening. Clock and latitude hang a huge moon low behind the citadel, so its towers stand out black;
	-- everything warm comes from fire and gold.
	Lobby = {
		Lighting = {
			ClockTime = 23.2,
			GeographicLatitude = -47,
			Brightness = 2.4,
			Ambient = c(84, 94, 142),
			OutdoorAmbient = c(100, 114, 176),
			ExposureCompensation = 0.35,
			EnvironmentDiffuseScale = 0.4,
			EnvironmentSpecularScale = 0.6,
		},
		Atmosphere = {
			Density = 0.3,
			Offset = 0.1,
			Color = c(92, 122, 196),
			Decay = c(48, 58, 120),
			Glare = 0,
			Haze = 1.6,
		},
		ColorCorrection = grade(c(240, 242, 255), -0.08, 0.12, 0),
		Bloom = bloom(0.5, 1.8),
		Sky = { StarCount = 5000, MoonAngularSize = 24 },
	},
	SunnyVillage = {
		Lighting = {
			ClockTime = 17.2,
			ExposureCompensation = 0.35,
			GeographicLatitude = -40,
			Brightness = 3.6,
			Ambient = c(150, 128, 142),
			OutdoorAmbient = c(198, 176, 182),
			EnvironmentDiffuseScale = 0.4,
			EnvironmentSpecularScale = 0.3,
		},
		Atmosphere = {
			Density = 0.31,
			Offset = 0,
			Color = c(240, 146, 132),
			Decay = c(150, 92, 120),
			Glare = 0.2,
			Haze = 2.6,
		},
		ColorCorrection = grade(c(255, 238, 220), 0.12, 0.2, 0),
		Bloom = bloom(0.6, 1.5),
		Sky = { SunAngularSize = 16, StarCount = 0 },
	},
	FrozenHarbor = {
		Lighting = {
			ClockTime = 1.5,
			ExposureCompensation = 0.05,
			GeographicLatitude = -30,
			Brightness = 4,
			Ambient = c(140, 150, 176),
			OutdoorAmbient = c(172, 184, 210),
			EnvironmentDiffuseScale = 0.4,
			EnvironmentSpecularScale = 0.3,
		},
		Atmosphere = {
			Density = 0.28,
			Offset = 0.1,
			Color = c(96, 150, 190),
			Decay = c(36, 70, 110),
			Glare = 0,
			Haze = 2,
		},
		ColorCorrection = grade(c(240, 247, 255), -0.05, 0.14, 0.02),
		Bloom = bloom(0.6, 1.5),
		Sky = { MoonAngularSize = 18, StarCount = 5000 },
	},
	VolcanoPath = preset(
		{ ClockTime = 14.6, Brightness = 2.4, Ambient = c(138, 126, 130), OutdoorAmbient = c(156, 142, 142) },
		{
			Density = 0.2,
			Offset = 0.1,
			Color = c(176, 140, 132),
			Decay = c(110, 72, 70),
			Glare = 0,
			Haze = 0.6,
		},
		grade(c(252, 246, 242), 0.14, 0.1, 0),
		bloom(0.25, 2)
	),
	ShatteredCrown = preset(
		{ ClockTime = 18.2, Brightness = 1.8, Ambient = c(96, 92, 140), OutdoorAmbient = c(116, 108, 160) },
		{
			Density = 0.22,
			Offset = 0.15,
			Color = c(120, 104, 170),
			Decay = c(70, 48, 110),
			Glare = 0,
			Haze = 0.8,
		},
		grade(c(240, 236, 255), 0.12, 0.16, 0),
		bloom(0.4, 1.9)
	),
}
