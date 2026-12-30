-- Lighting per map and for the lobby. The keys are Roblox property names, so the client can copy them over:
-- Lighting -> Lighting, Atmosphere -> Atmosphere, ColorCorrection -> ColorCorrectionEffect.
local c = Color3.fromRGB

local function preset(lighting, atmosphere, tint, saturation)
	lighting.GeographicLatitude = 25
	return {
		Lighting = lighting,
		Atmosphere = atmosphere,
		ColorCorrection = { TintColor = tint, Saturation = saturation, Contrast = 0.04, Brightness = 0 },
	}
end

return {
	Lobby = preset(
		{ ClockTime = 14.2, Brightness = 2.2, Ambient = c(130, 126, 150), OutdoorAmbient = c(150, 148, 165) },
		{
			Density = 0.24,
			Offset = 0.25,
			Color = c(196, 220, 255),
			Decay = c(120, 150, 210),
			Glare = 0,
			Haze = 1,
		},
		c(255, 250, 242),
		0.12
	),
	SunnyVillage = preset(
		{ ClockTime = 13.4, Brightness = 2.3, Ambient = c(128, 124, 130), OutdoorAmbient = c(146, 146, 150) },
		{
			Density = 0.2,
			Offset = 0.25,
			Color = c(206, 228, 255),
			Decay = c(150, 180, 220),
			Glare = 0,
			Haze = 0.6,
		},
		c(255, 248, 236),
		0.12
	),
	FrozenHarbor = preset(
		{ ClockTime = 10.2, Brightness = 1.7, Ambient = c(112, 128, 160), OutdoorAmbient = c(122, 140, 172) },
		{
			Density = 0.22,
			Offset = 0.2,
			Color = c(198, 220, 248),
			Decay = c(130, 165, 215),
			Glare = 0,
			Haze = 0.8,
		},
		c(236, 246, 255),
		0.08
	),
	VolcanoPath = preset(
		{ ClockTime = 14.6, Brightness = 2.6, Ambient = c(190, 150, 140), OutdoorAmbient = c(196, 162, 152) },
		{
			Density = 0.24,
			Offset = 0.1,
			Color = c(226, 160, 128),
			Decay = c(150, 74, 60),
			Glare = 0,
			Haze = 1.2,
		},
		c(255, 238, 226),
		0.14
	),
}
