-- Hero definitions. Every number the simulation uses for a hero is here.
--
-- forms[1..3] are the in-run levels, forms[4] is the evolved Champion form.
-- Fields per form:
--   damage, interval (s), range (studs)
--   targets        max monsters hit (single / chain / pulse)
--   splash         radius around the primary target
--   chainRange     jump distance for chain attacks, falloff = damage kept per jump
--   cone           half angle in degrees
--   slow, slowTime / root (s) / stun (s) / pull (studs) / burn (damage per s), burnTime
--   pierce         share of armor ignored (0..1), armorBonus = damage multiplier vs armored
-- hunt: this hero leaves its spot. speed = studs per second, leash = how far from home it still goes for a monster.
-- shape: "single" | "splash" | "chain" | "cone" | "pulse"
local Heroes = {}

Heroes.ORDER = {
	"BakerBram",
	"FisherFinn",
	"BeeKeeperBea",
	"BlacksmithBerta",
	"GardenerGwen",
	"PiratePip",
	"WizardWisp",
	"DragonPupDodo",
}
Heroes.STARTERS = { "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta" }
Heroes.MAX_LEVEL = 3
Heroes.CHAMPION = 4

Heroes.defs = {
	BakerBram = {
		name = "Bram Blackoven",
		rarity = "common",
		cost = 150,
		shape = "splash",
		hitsAir = false,
		blurb = "Hurls burning loaves that blow up a whole crowd.",
		formNames = { "Oven Hand", "Firebaker", "Master of Embers", "Oven Titan" },
		forms = {
			{ damage = 34, interval = 2.0, range = 20, splash = 7 },
			{ damage = 74, interval = 1.9, range = 22, splash = 7.5 },
			{ damage = 160, interval = 1.8, range = 24, splash = 8.5 },
			{ damage = 330, interval = 1.7, range = 26, splash = 10, stun = 0.25 },
		},
		special = {
			id = "GiantLoaf",
			name = "Meteor Loaf",
			cooldown = 35,
			text = "A blazing loaf the size of a house falls on the front of the wave.",
		},
	},
	FisherFinn = {
		name = "Finn Deephook",
		rarity = "common",
		cost = 100,
		shape = "single",
		hitsAir = true,
		blurb = "Harpoons monsters, drags them back and slows them.",
		formNames = { "Harpooner", "Deep Hunter", "Leviathan Hook", "Lord of the Abyss" },
		forms = {
			{ damage = 16, interval = 1.5, range = 20, targets = 1, pull = 3, slow = 0.25, slowTime = 1.5 },
			{ damage = 34, interval = 1.4, range = 22, targets = 1, pull = 3.5, slow = 0.3, slowTime = 1.8 },
			{ damage = 72, interval = 1.3, range = 24, targets = 2, pull = 4, slow = 0.35, slowTime = 2 },
			{ damage = 130, interval = 1.2, range = 26, targets = 3, pull = 4.5, slow = 0.4, slowTime = 2.2 },
		},
		special = {
			id = "BigCatch",
			name = "Kraken Haul",
			cooldown = 40,
			text = "Tentacles grab every monster in range and drag them back.",
		},
	},
	BeeKeeperBea = {
		name = "Bea Hivemother",
		rarity = "common",
		cost = 125,
		shape = "pulse",
		hitsAir = true,
		blurb = "Commands a swarm that tears into many monsters at once.",
		formNames = { "Stinger", "Swarm Caller", "Hive Warlord", "Queen of Venom" },
		forms = {
			{ damage = 9, interval = 0.8, range = 17, targets = 3 },
			{ damage = 20, interval = 0.75, range = 18, targets = 4 },
			{ damage = 39, interval = 0.7, range = 20, targets = 5 },
			{ damage = 71, interval = 0.65, range = 22, targets = 7, slow = 0.15, slowTime = 0.8 },
		},
		special = {
			id = "QueensSwarm",
			name = "Death Swarm",
			cooldown = 35,
			text = "A black swarm shreds everything in range for 5 seconds.",
		},
	},
	BlacksmithBerta = {
		name = "Berta Forgebreaker",
		rarity = "common",
		cost = 150,
		shape = "single",
		hitsAir = false,
		hunt = { speed = 17, leash = 38 },
		blurb = "Hunter. Charges at monsters and shatters their armor.",
		formNames = { "Hammer Hand", "Forge Guard", "Siege Smith", "Iron Colossus" },
		forms = {
			{ damage = 13, interval = 0.6, range = 12, targets = 1, pierce = 0.6, armorBonus = 1.3 },
			{ damage = 28, interval = 0.55, range = 13, targets = 1, pierce = 0.8, armorBonus = 1.4 },
			{ damage = 59, interval = 0.5, range = 14, targets = 1, pierce = 1, armorBonus = 1.5 },
			{ damage = 101, interval = 0.45, range = 16, targets = 2, pierce = 1, armorBonus = 1.6 },
		},
		special = {
			id = "AnvilDrop",
			name = "Anvil Fall",
			cooldown = 35,
			text = "A glowing anvil crashes down: huge damage and a long stun.",
		},
	},
	GardenerGwen = {
		name = "Gwen Thornveil",
		rarity = "rare",
		cost = 200,
		shape = "pulse",
		hitsAir = false,
		hunt = { speed = 15, leash = 34 },
		blurb = "Hunter. Stalks the road and roots monsters to the ground.",
		formNames = { "Thorn Scout", "Briar Witch", "Rootbinder", "Wrath of the Wild" },
		forms = {
			{ damage = 29, interval = 2.6, range = 17, targets = 3, root = 0.7 },
			{ damage = 62, interval = 2.5, range = 18, targets = 4, root = 0.8 },
			{ damage = 130, interval = 2.4, range = 20, targets = 5, root = 0.9 },
			{ damage = 221, interval = 2.3, range = 22, targets = 7, root = 1.0, burn = 59, burnTime = 3 },
		},
		special = {
			id = "BrambleWall",
			name = "Bramble Prison",
			cooldown = 40,
			text = "Roots every ground monster in range for 3 seconds.",
		},
	},
	PiratePip = {
		name = "Pip Blackpowder",
		rarity = "rare",
		cost = 250,
		shape = "splash",
		hitsAir = true,
		blurb = "A siege cannon with enormous reach and a long reload.",
		formNames = { "Deck Gunner", "Cannoneer", "Dread Captain", "Terror of the Tides" },
		forms = {
			{ damage = 96, interval = 3.4, range = 38, splash = 4 },
			{ damage = 208, interval = 3.3, range = 41, splash = 4.5 },
			{ damage = 448, interval = 3.2, range = 44, splash = 5 },
			{ damage = 864, interval = 3.0, range = 48, splash = 6.5 },
		},
		special = {
			id = "Broadside",
			name = "Broadside",
			cooldown = 40,
			text = "Fires five cannonballs at the front of the wave.",
		},
	},
	WizardWisp = {
		name = "Wisp Stormcaller",
		rarity = "epic",
		cost = 325,
		shape = "chain",
		hitsAir = true,
		blurb = "Lightning that leaps from monster to monster.",
		formNames = { "Spark", "Stormbound", "Thunder Lord", "Living Storm" },
		forms = {
			{ damage = 60, interval = 1.5, range = 22, targets = 4, chainRange = 11, falloff = 0.85 },
			{ damage = 129, interval = 1.4, range = 24, targets = 5, chainRange = 12, falloff = 0.85 },
			{ damage = 270, interval = 1.3, range = 26, targets = 6, chainRange = 13, falloff = 0.88 },
			{
				damage = 471,
				interval = 1.2,
				range = 28,
				targets = 8,
				chainRange = 14,
				falloff = 0.9,
				stun = 0.15,
			},
		},
		special = {
			id = "Thunderstorm",
			name = "Thunderstorm",
			cooldown = 40,
			text = "Lightning strikes twelve monsters at once.",
		},
	},
	DragonPupDodo = {
		name = "Cinderwing",
		rarity = "legendary",
		cost = 450,
		shape = "cone",
		hitsAir = true,
		hunt = { speed = 21, leash = 48 },
		blurb = "Hunter. A dragon that chases its prey and burns everything in front of it.",
		formNames = { "Hatchling", "Flame Drake", "War Drake", "Sky Tyrant" },
		forms = {
			{ damage = 23, interval = 0.6, range = 18, cone = 28, burn = 9, burnTime = 2 },
			{ damage = 48, interval = 0.55, range = 20, cone = 30, burn = 21, burnTime = 2 },
			{ damage = 100, interval = 0.5, range = 22, cone = 32, burn = 40, burnTime = 2.5 },
			{ damage = 169, interval = 0.45, range = 26, cone = 38, burn = 73, burnTime = 3 },
		},
		special = {
			id = "Inferno",
			name = "Inferno",
			cooldown = 40,
			text = "Breathes a storm of fire over everything in range.",
		},
	},
}

function Heroes.get(heroId)
	return type(heroId) == "string" and Heroes.defs[heroId] or nil
end

return Heroes
