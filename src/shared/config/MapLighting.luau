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
	Lobby = preset(
		{ ClockTime = 14.8, Brightness = 2.3, Ambient = c(122, 118, 148), OutdoorAmbient = c(140, 138, 164) },
		{
			Density = 0.24,
			Offset = 0.25,
			Color = c(188, 218, 255),
			Decay = c(110, 140, 215),
			Glare = 0.2,
			Haze = 1,
		},
		grade(c(255, 248, 238), 0.2, 0.08, 0),
		bloom(0.6, 1.7)
	),
	SunnyVillage = {
		Lighting = {
			ClockTime = 17.2,
			ExposureCompensation = 0.3,
			GeographicLatitude = -40,
			Brightness = 3.6,
			Ambient = c(122, 104, 122),
			OutdoorAmbient = c(150, 132, 146),
		},
		Atmosphere = {
			Density = 0.36,
			Offset = 0,
			Color = c(240, 146, 132),
			Decay = c(150, 92, 120),
			Glare = 0.2,
			Haze = 2.6,
		},
		ColorCorrection = grade(c(255, 238, 220), 0.12, 0.16, 0.01),
		Bloom = bloom(0.6, 1.5),
	},
	FrozenHarbor = {
		Lighting = {
			ClockTime = 1.5,
			ExposureCompensation = 0.15,
			GeographicLatitude = -30,
			Brightness = 4,
			Ambient = c(140, 150, 176),
			OutdoorAmbient = c(172, 184, 210),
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
