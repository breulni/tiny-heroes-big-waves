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
	SunnyVillage = preset(
		{ ClockTime = 14.3, Brightness = 2.4, Ambient = c(112, 112, 128), OutdoorAmbient = c(132, 136, 150) },
		{
			Density = 0.18,
			Offset = 0.25,
			Color = c(206, 228, 255),
			Decay = c(150, 180, 220),
			Glare = 0,
			Haze = 0.5,
		},
		grade(c(255, 246, 230), 0.18, 0.08, 0),
		bloom(0.45, 1.8)
	),
	FrozenHarbor = preset(
		{ ClockTime = 9.4, Brightness = 1.5, Ambient = c(92, 112, 156), OutdoorAmbient = c(104, 126, 170) },
		{
			Density = 0.2,
			Offset = 0.2,
			Color = c(186, 212, 250),
			Decay = c(120, 150, 220),
			Glare = 0,
			Haze = 0.6,
		},
		grade(c(238, 246, 255), 0.22, 0.14, -0.03),
		bloom(0.35, 2)
	),
	VolcanoPath = preset(
		{ ClockTime = 15.2, Brightness = 2.4, Ambient = c(158, 116, 100), OutdoorAmbient = c(172, 130, 112) },
		{
			Density = 0.22,
			Offset = 0.1,
			Color = c(214, 138, 110),
			Decay = c(130, 56, 56),
			Glare = 0,
			Haze = 1,
		},
		grade(c(255, 238, 226), 0.18, 0.12, 0),
		bloom(0.55, 1.6)
	),
}
