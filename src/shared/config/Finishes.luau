-- Colour schemes that skins are made of. metal = the body, edge = the part that glows, grip = leather and wood.
-- fx = particles on a weapon. armor = tint of the armor, when metal is too pale or too dark for its texture.
local c = Color3.fromRGB
return {
	steel = { metal = c(172, 178, 190), edge = c(140, 186, 236), grip = c(84, 58, 42) },
	ember = { metal = c(104, 50, 38), edge = c(255, 112, 30), grip = c(58, 34, 28), fx = "fire" },
	frost = {
		armor = c(70, 130, 255),
		metal = c(150, 202, 236),
		edge = c(50, 180, 255),
		grip = c(48, 68, 108),
		fx = "sparkle",
	},
	gold = { armor = c(255, 180, 40), metal = c(242, 190, 66), edge = c(255, 200, 70), grip = c(112, 38, 40) },
	obsidian = { armor = c(92, 60, 140), metal = c(36, 32, 46), edge = c(172, 72, 255), grip = c(24, 20, 30) },
	venom = { metal = c(62, 92, 50), edge = c(132, 255, 70), grip = c(40, 50, 30), fx = "smoke" },
	royal = { armor = c(50, 80, 255), metal = c(66, 88, 196), edge = c(255, 180, 40), grip = c(38, 34, 92) },
	blood = { metal = c(118, 22, 30), edge = c(255, 52, 60), grip = c(38, 14, 18) },
	bone = { metal = c(226, 214, 188), edge = c(240, 190, 110), grip = c(92, 72, 54) },
	storm = {
		armor = c(90, 110, 200),
		metal = c(88, 100, 134),
		edge = c(255, 214, 40),
		grip = c(44, 50, 72),
		fx = "sparkle",
	},
	void = {
		armor = c(130, 40, 220),
		metal = c(48, 24, 82),
		edge = c(232, 82, 255),
		grip = c(20, 12, 34),
		fx = "smoke",
	},
	jade = { metal = c(62, 172, 122), edge = c(60, 240, 150), grip = c(92, 66, 42) },
	rose = { metal = c(232, 132, 172), edge = c(255, 110, 180), grip = c(122, 48, 80), fx = "sparkle" },
	sun = { metal = c(255, 152, 52), edge = c(255, 186, 50), grip = c(122, 58, 22), fx = "fire" },
	ocean = { metal = c(32, 112, 152), edge = c(20, 210, 200), grip = c(20, 48, 70) },
	ghost = {
		armor = c(70, 220, 200),
		metal = c(172, 232, 222),
		edge = c(90, 235, 205),
		grip = c(68, 98, 98),
		fx = "smoke",
	},
	galaxy = {
		metal = c(62, 42, 128),
		edge = c(80, 150, 255),
		grip = c(28, 20, 60),
		fx = "sparkle",
		shine = 0.2,
	},
}
