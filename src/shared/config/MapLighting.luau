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
			ClockTime = 17.35,
			GeographicLatitude = -38,
			Brightness = 3,
			Ambient = c(74, 66, 92),
			OutdoorAmbient = c(96, 84, 112),
		},
		Atmosphere = {
			Density = 0.3,
			Offset = 0.1,
			Color = c(255, 164, 104),
			Decay = c(150, 62, 44),
			Glare = 0.4,
			Haze = 1.8,
		},
		ColorCorrection = grade(c(255, 238, 220), 0.12, 0.16, 0.01),
		Bloom = bloom(0.6, 1.5),
	},
	FrozenHarbor = {
		Lighting = {
			ClockTime = 0.6,
			GeographicLatitude = 30,
			Brightness = 2.6,
			Ambient = c(62, 82, 128),
			OutdoorAmbient = c(82, 108, 156),
		},
		Atmosphere = {
			Density = 0.28,
			Offset = 0.1,
			Color = c(96, 150, 190),
			Decay = c(36, 70, 110),
			Glare = 0,
			Haze = 1.2,
		},
		ColorCorrection = grade(c(232, 246, 255), 0.14, 0.16, 0),
		Bloom = bloom(0.6, 1.5),
	},
	-- ash dusk: a red sun behind the smoke, so lava and fire carry the warm light
	VolcanoPath = {
		Lighting = {
			ClockTime = 16.9,
			GeographicLatitude = -38,
			Brightness = 2.8,
			Ambient = c(140, 120, 124),
			OutdoorAmbient = c(158, 134, 138),
		},
		Atmosphere = {
			Density = 0.32,
			Offset = 0.1,
			Color = c(186, 74, 48),
			Decay = c(110, 26, 20),
			Glare = 0,
			Haze = 2.4,
		},
		ColorCorrection = grade(c(255, 234, 222), 0.08, 0.16, 0.01),
		Bloom = bloom(0.55, 1.5),
	},
	-- midnight storm: violet haze, cold light from above
	ShatteredCrown = {
		Lighting = {
			ClockTime = 0.5,
			GeographicLatitude = 30,
			Brightness = 3.6,
			Ambient = c(146, 132, 172),
			OutdoorAmbient = c(168, 152, 200),
		},
		Atmosphere = {
			Density = 0.3,
			Offset = 0.1,
			Color = c(120, 76, 190),
			Decay = c(56, 26, 110),
			Glare = 0,
			Haze = 2,
		},
		ColorCorrection = grade(c(244, 234, 255), 0.02, 0.14, 0.04),
		Bloom = bloom(0.6, 1.5),
	},
}
