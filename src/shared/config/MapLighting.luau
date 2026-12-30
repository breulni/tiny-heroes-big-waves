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
			Brightness = 2.7,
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
	-- night under burning smoke; the warm light comes from the lava, the grade and the haze ring
	VolcanoPath = {
		Lighting = {
			-- the other places set these, so they have to be put back here
			ExposureCompensation = 0,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ClockTime = 0.4,
			GeographicLatitude = 30,
			Brightness = 4.5,
			Ambient = c(196, 176, 176),
			OutdoorAmbient = c(222, 198, 196),
		},
		Atmosphere = {
			Density = 0.32,
			Offset = 0.1,
			Color = c(186, 74, 48),
			Decay = c(110, 26, 20),
			Glare = 0,
			Haze = 2.4,
		},
		ColorCorrection = grade(c(255, 238, 226), 0, 0.1, 0.03),
		Bloom = bloom(0.55, 1.5),
		Sky = { StarCount = 400, MoonAngularSize = 0 },
	},
	-- midnight storm: violet haze, cold light from above
	ShatteredCrown = {
		Lighting = {
			-- the other places set these, so they have to be put back here
			ExposureCompensation = 0,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ClockTime = 0.5,
			GeographicLatitude = 30,
			Brightness = 3.6,
			Ambient = c(162, 150, 186),
			OutdoorAmbient = c(184, 170, 212),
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
		Sky = { StarCount = 5000, MoonAngularSize = 24 },
	},

	-- a sick green dusk over black water, cold light through the fog
	BlackMire = {
		Lighting = {
			ExposureCompensation = 0.85,
			EnvironmentDiffuseScale = 0.2,
			EnvironmentSpecularScale = 0.2,
			ClockTime = 23.4,
			GeographicLatitude = -50,
			Brightness = 3.8,
			Ambient = c(136, 160, 140),
			OutdoorAmbient = c(164, 190, 166),
		},
		Atmosphere = {
			Density = 0.25,
			Offset = 0.1,
			Color = c(92, 150, 112),
			Decay = c(28, 62, 54),
			Glare = 0,
			Haze = 2.4,
		},
		ColorCorrection = grade(c(236, 255, 236), 0, 0.14, 0.02),
		Bloom = bloom(0.6, 1.5),
		Sky = { StarCount = 800, MoonAngularSize = 17 },
	},
	-- the last gold of the evening, long before the dead wake
	SunTombs = {
		Lighting = {
			ExposureCompensation = 0.1,
			EnvironmentDiffuseScale = 0.3,
			EnvironmentSpecularScale = 0.2,
			ClockTime = 16.6,
			GeographicLatitude = -35,
			Brightness = 2.5,
			Ambient = c(158, 138, 122),
			OutdoorAmbient = c(196, 172, 148),
		},
		Atmosphere = {
			Density = 0.3,
			Offset = 0,
			Color = c(238, 184, 112),
			Decay = c(160, 96, 60),
			Glare = 0.2,
			Haze = 2.4,
		},
		ColorCorrection = grade(c(255, 242, 220), 0.04, 0.16, 0),
		Bloom = bloom(0.55, 1.6),
		Sky = { SunAngularSize = 18, StarCount = 0 },
	},
	-- no sun and no moon: the only light comes out of the rift
	AbyssGate = {
		Lighting = {
			ExposureCompensation = 0.05,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ClockTime = 0,
			GeographicLatitude = 30,
			Brightness = 3.8,
			Ambient = c(148, 158, 190),
			OutdoorAmbient = c(170, 182, 216),
		},
		Atmosphere = {
			Density = 0.26,
			Offset = 0.1,
			Color = c(52, 48, 104),
			Decay = c(110, 20, 60),
			Glare = 0,
			Haze = 1.6,
		},
		ColorCorrection = grade(c(236, 244, 255), 0.04, 0.18, 0.02),
		Bloom = bloom(0.7, 1.4),
		Sky = { StarCount = 5000, MoonAngularSize = 0 },
	},
}
