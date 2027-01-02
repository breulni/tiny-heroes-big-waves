-- Lighting per map and for the lobby. The keys are Roblox property names, so the client can copy them over:
-- Lighting -> Lighting, Atmosphere -> Atmosphere, ColorCorrection -> ColorCorrectionEffect, Bloom -> BloomEffect.
local c = Color3.fromRGB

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
	-- the last sun over the ridge: orange light from behind, long blue shadows towards the camera
	SunnyVillage = {
		Lighting = {
			ClockTime = 15,
			GeographicLatitude = 44,
			Brightness = 4,
			ExposureCompensation = 0.08,
			Ambient = c(70, 62, 96),
			OutdoorAmbient = c(112, 98, 146),
			ColorShift_Top = c(110, 48, 0),
			EnvironmentDiffuseScale = 0.35,
			EnvironmentSpecularScale = 0.3,
		},
		Atmosphere = {
			Density = 0.27,
			Offset = 0.1,
			Color = c(232, 148, 120),
			Decay = c(150, 80, 110),
			Glare = 0.2,
			Haze = 1.6,
		},
		ColorCorrection = grade(c(255, 236, 220), 0.1, 0.16, -0.01),
		Bloom = bloom(0.5, 1.7),
		Sky = { SunAngularSize = 16, StarCount = 0 },
		-- colour of the terrain materials
		Land = {
			LeafyGrass = c(102, 104, 58),
			Ground = c(116, 88, 62),
			Cobblestone = c(214, 178, 140),
			Mud = c(98, 74, 56),
			Rock = c(116, 104, 102),
			Slate = c(110, 104, 124),
		},
	},
	FrozenHarbor = {
		Lighting = {
			ColorShift_Top = c(0, 10, 24),
			ClockTime = 2.7,
			ExposureCompensation = 0.25,
			GeographicLatitude = 41,
			Brightness = 7,
			Ambient = c(96, 104, 134),
			OutdoorAmbient = c(132, 146, 184),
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
		Land = {
			Snow = c(190, 204, 228),
			Glacier = c(120, 160, 196),
			Cobblestone = c(196, 186, 178),
			Ground = c(98, 96, 108),
			Slate = c(92, 104, 132),
			Ice = c(96, 150, 186),
		},
	},
	-- night under burning smoke; the warm light comes from the lava, the grade and the haze ring
	VolcanoPath = {
		Lighting = {
			ColorShift_Top = c(110, 30, 0),
			-- the other places set these, so they have to be put back here
			ExposureCompensation = 0.2,
			EnvironmentDiffuseScale = 0.2,
			EnvironmentSpecularScale = 0,
			ClockTime = 14.8,
			GeographicLatitude = 42,
			Brightness = 3,
			Ambient = c(104, 78, 80),
			OutdoorAmbient = c(148, 108, 104),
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
		Land = {
			Basalt = c(64, 54, 56),
			CrackedLava = c(255, 96, 30),
			Cobblestone = c(190, 170, 152),
			Ground = c(112, 92, 86),
			Mud = c(82, 62, 56),
			Rock = c(96, 80, 82),
		},
	},
	-- midnight storm: violet haze, cold light from above
	ShatteredCrown = {
		Lighting = {
			-- the other places set these, so they have to be put back here
			ExposureCompensation = 0.25,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ClockTime = 2.7,
			GeographicLatitude = 41,
			Brightness = 7,
			Ambient = c(104, 94, 138),
			OutdoorAmbient = c(140, 128, 184),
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
		Land = {
			Ground = c(120, 110, 138),
			Mud = c(86, 74, 96),
			Pavement = c(128, 120, 150),
			Cobblestone = c(206, 196, 218),
			Rock = c(84, 76, 104),
		},
	},

	-- a sick green dusk over black water, cold light through the fog
	BlackMire = {
		Lighting = {
			ExposureCompensation = 0.8,
			EnvironmentDiffuseScale = 0.2,
			EnvironmentSpecularScale = 0.2,
			ClockTime = 2.7,
			GeographicLatitude = 41,
			Brightness = 3.8,
			Ambient = c(140, 146, 156),
			OutdoorAmbient = c(168, 176, 184),
		},
		Atmosphere = {
			Density = 0.25,
			Offset = 0.1,
			Color = c(84, 130, 136),
			Decay = c(26, 52, 60),
			Glare = 0,
			Haze = 2.4,
		},
		ColorCorrection = grade(c(250, 252, 244), 0, 0.2, 0.03),
		Bloom = bloom(0.6, 1.5),
		Sky = { StarCount = 800, MoonAngularSize = 17 },
	},
	-- the last gold of the evening, long before the dead wake
	SunTombs = {
		Lighting = {
			ColorShift_Top = c(100, 52, 0),
			ExposureCompensation = 0.02,
			EnvironmentDiffuseScale = 0.3,
			EnvironmentSpecularScale = 0.2,
			ClockTime = 14.8,
			GeographicLatitude = 41,
			Brightness = 2.8,
			Ambient = c(128, 108, 126),
			OutdoorAmbient = c(190, 160, 166),
		},
		Atmosphere = {
			Density = 0.3,
			Offset = 0,
			Color = c(238, 184, 112),
			Decay = c(160, 96, 60),
			Glare = 0.2,
			Haze = 2.4,
		},
		ColorCorrection = grade(c(255, 240, 220), 0.1, 0.26, -0.02),
		Bloom = bloom(0.55, 1.6),
		Sky = { SunAngularSize = 18, StarCount = 0 },
		Land = {
			Sand = c(166, 122, 80),
			Sandstone = c(178, 122, 80),
			Limestone = c(210, 170, 120),
			Pavement = c(168, 138, 104),
			Cobblestone = c(232, 206, 164),
			Ground = c(150, 110, 70),
		},
	},
	-- no sun and no moon: the only light comes out of the rift
	AbyssGate = {
		Lighting = {
			ExposureCompensation = 0.5,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ClockTime = 2.7,
			GeographicLatitude = 41,
			Brightness = 8.5,
			ColorShift_Top = c(80, 52, 10), -- moonlight a shade warmer than the ground, so figures stand out
			Ambient = c(132, 134, 164),
			OutdoorAmbient = c(168, 174, 214),
		},
		Atmosphere = {
			Density = 0.26,
			Offset = 0.1,
			Color = c(52, 48, 104),
			Decay = c(70, 34, 116),
			Glare = 0,
			Haze = 1.6,
		},
		ColorCorrection = grade(c(240, 244, 255), 0.04, 0.27, 0.03),
		Bloom = bloom(0.7, 1.4),
		Sky = { StarCount = 5000, MoonAngularSize = 0 },
		Land = {
			Ground = c(56, 72, 98),
			Mud = c(64, 54, 80),
			Asphalt = c(40, 40, 58),
			Cobblestone = c(232, 208, 178),
			Rock = c(60, 58, 84),
		},
	},
}
