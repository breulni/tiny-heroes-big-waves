-- Cosmetic only. Hero skins recolour a hero, crystal skins recolour the crystal. No stats, ever.
-- source: "shop" (Robux or stars), "pass" (battle pass tier), "stars" (stars only) or "goal" (earned, see Wardrobe).
local c = Color3.fromRGB
local Skins = {
	ORDER = {
		"BramChocolate",
		"FinnCoral",
		"BeaMidnight",
		"BertaCopper",
		"GwenAutumn",
		"PipGhost",
		"WispSunset",
		"DodoFrost",
		"CrystalRuby",
		"CrystalEmerald",
		"CrystalGolden",
		"BramGalaxy",
		"BertaNeon",
		"CrystalAurora",
	},
	defs = {
		BramChocolate = {
			name = "Rustclad Bram",
			kind = "hero",
			heroId = "BakerBram",
			source = "shop",
			robux = 99,
			stars = 300,
			palette = { primary = c(110, 66, 40), secondary = c(245, 225, 200), accent = c(230, 90, 120) },
		},
		FinnCoral = {
			name = "Coral Finn",
			kind = "hero",
			heroId = "FisherFinn",
			source = "shop",
			robux = 99,
			stars = 300,
			palette = { primary = c(255, 120, 100), secondary = c(255, 235, 200), accent = c(40, 190, 190) },
		},
		BeaMidnight = {
			name = "Midnight Bea",
			kind = "hero",
			heroId = "BeeKeeperBea",
			source = "shop",
			robux = 99,
			stars = 300,
			palette = { primary = c(50, 50, 100), secondary = c(190, 200, 255), accent = c(255, 220, 90) },
		},
		BertaCopper = {
			name = "Copper Berta",
			kind = "hero",
			heroId = "BlacksmithBerta",
			source = "shop",
			robux = 99,
			stars = 300,
			palette = { primary = c(200, 115, 70), secondary = c(70, 55, 60), accent = c(90, 210, 180) },
		},
		GwenAutumn = {
			name = "Autumn Gwen",
			kind = "hero",
			heroId = "GardenerGwen",
			source = "shop",
			robux = 149,
			stars = 450,
			palette = { primary = c(220, 120, 40), secondary = c(120, 70, 45), accent = c(250, 200, 70) },
		},
		PipGhost = {
			name = "Ghost Ship Pip",
			kind = "hero",
			heroId = "PiratePip",
			source = "shop",
			robux = 149,
			stars = 450,
			palette = { primary = c(130, 220, 200), secondary = c(40, 60, 75), accent = c(230, 255, 245) },
		},
		WispSunset = {
			name = "Sunset Wisp",
			kind = "hero",
			heroId = "WizardWisp",
			source = "shop",
			robux = 199,
			stars = 600,
			palette = { primary = c(255, 120, 90), secondary = c(120, 50, 120), accent = c(255, 220, 110) },
		},
		DodoFrost = {
			name = "Frostwing",
			kind = "hero",
			heroId = "DragonPupDodo",
			source = "shop",
			robux = 399,
			stars = 1200,
			palette = { primary = c(130, 205, 255), secondary = c(240, 250, 255), accent = c(80, 110, 220) },
		},
		CrystalRuby = {
			name = "Ruby Crystal",
			kind = "crystal",
			source = "shop",
			robux = 99,
			stars = 300,
			color = c(235, 50, 80),
		},
		CrystalEmerald = {
			name = "Emerald Crystal",
			kind = "crystal",
			source = "shop",
			robux = 99,
			stars = 300,
			color = c(50, 210, 120),
		},
		CrystalGolden = {
			name = "Golden Crystal",
			kind = "crystal",
			source = "shop",
			robux = 199,
			stars = 600,
			color = c(255, 200, 50),
		},
		BramGalaxy = {
			name = "Starforged Bram",
			kind = "hero",
			heroId = "BakerBram",
			source = "pass",
			palette = { primary = c(80, 50, 160), secondary = c(230, 220, 255), accent = c(90, 220, 255) },
		},
		BertaNeon = {
			name = "Witchfire Berta",
			kind = "hero",
			heroId = "BlacksmithBerta",
			source = "pass",
			palette = { primary = c(40, 230, 160), secondary = c(45, 45, 70), accent = c(255, 80, 200) },
		},
		CrystalAurora = {
			name = "Aurora Crystal",
			kind = "crystal",
			source = "pass",
			color = c(150, 120, 255),
		},
	},
}

-- Four finishes for every defender. The two free ones come for all defenders at once.
local DEFENDERS = {
	{ "BakerBram", "Bram" },
	{ "FisherFinn", "Finn" },
	{ "BeeKeeperBea", "Bea" },
	{ "BlacksmithBerta", "Berta" },
	{ "GardenerGwen", "Gwen" },
	{ "PiratePip", "Pip" },
	{ "WizardWisp", "Wisp" },
	{ "DragonPupDodo", "Cinderwing" },
}
local FINISHES = {
	{
		id = "Crimson",
		goal = { "kills", 1000 },
		palette = { primary = c(214, 44, 48), secondary = c(60, 20, 24), accent = c(255, 90, 80) },
	},
	{
		id = "Shadow",
		goal = { "waves", 120 },
		palette = { primary = c(74, 58, 112), secondary = c(24, 20, 34), accent = c(178, 90, 255) },
	},
	{
		id = "Frozen",
		stars = 350,
		palette = { primary = c(120, 200, 255), secondary = c(230, 246, 255), accent = c(150, 240, 255) },
	},
	{
		id = "Golden",
		stars = 600,
		palette = { primary = c(255, 196, 60), secondary = c(120, 70, 20), accent = c(255, 232, 140) },
	},
}
local function add(id, def)
	def.source = if def.goal then "goal" else "stars"
	Skins.defs[id] = def
	table.insert(Skins.ORDER, id)
end
for _, finish in FINISHES do
	for _, defender in DEFENDERS do
		add(finish.id .. defender[2], {
			name = `{finish.id} {defender[2]}`,
			kind = "hero",
			heroId = defender[1],
			goal = finish.goal,
			stars = finish.stars,
			palette = finish.palette,
		})
	end
end
for _, crystal in
	{
		{ "CrystalSunfire", "Sunfire Crystal", c(255, 140, 40), goal = { "wins", 5 } },
		{ "CrystalBlood", "Bloodstone", c(160, 10, 24), goal = { "bosses", 15 } },
		{ "CrystalVoid", "Void Crystal", c(120, 30, 200), goal = { "bestEndless", 10 } },
		{ "CrystalFrost", "Frost Crystal", c(170, 230, 255), stars = 250 },
		{ "CrystalRose", "Rose Crystal", c(255, 130, 190), stars = 250 },
		{ "CrystalVenom", "Venom Crystal", c(170, 255, 50), stars = 350 },
	}
do
	add(crystal[1], {
		name = crystal[2],
		kind = "crystal",
		color = crystal[3],
		goal = crystal.goal,
		stars = crystal.stars,
	})
end

return Skins
