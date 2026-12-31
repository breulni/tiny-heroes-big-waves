-- Relics: after some waves the team picks one of three. They last for this run only and change how it plays.
-- Numbers used by the simulation (server/run/Relics) live here too, so text and effect cannot drift apart.
local c = Color3.fromRGB

local Relics = {}

Relics.AFTER_WAVES = { 3, 7, 11, 15 }
Relics.CHOICES = 3
Relics.CHOOSE_TIME = 20 -- seconds; without a vote the first option is taken

Relics.ORDER = {
	"EmberHeart",
	"FrostBrand",
	"Headsman",
	"WarDrum",
	"GreedIdol",
	"HawkEye",
	"TwinFangs",
	"LoneWolf",
	"IronPhalanx",
	"StormTotem",
	"Hourglass",
	"GiantSlayer",
	"CrystalWrath",
	"WarChest",
}

Relics.defs = {
	EmberHeart = {
		name = "Ember Heart",
		text = "Burning monsters explode when they die.",
		icon = "flame",
		color = c(255, 120, 40),
		radius = 9,
		share = 0.25, -- of the dead monster's full health
	},
	FrostBrand = {
		name = "Frost Brand",
		text = "Slowed or held monsters take 25% more damage.",
		icon = "snow",
		color = c(120, 210, 255),
		bonus = 0.25,
	},
	Headsman = {
		name = "Headsman's Axe",
		text = "Monsters below 15% health die at once. Not bosses.",
		icon = "axe",
		color = c(220, 60, 60),
		below = 0.15,
	},
	WarDrum = {
		name = "War Drum",
		text = "Overdrive charges twice as fast.",
		icon = "drum",
		color = c(255, 170, 60),
		factor = 2,
	},
	GreedIdol = {
		name = "Idol of Greed",
		text = "Kills pay 30% more coins, but monsters get 8% more health.",
		icon = "coin",
		color = c(255, 205, 70),
		coins = 0.3,
		hp = 0.08,
	},
	HawkEye = {
		name = "Hawk Eye",
		text = "All defenders see 15% further.",
		icon = "eye",
		color = c(120, 230, 140),
		range = 0.15,
	},
	TwinFangs = {
		name = "Twin Fangs",
		text = "Every fourth attack strikes twice.",
		icon = "fangs",
		color = c(200, 90, 255),
		every = 4,
	},
	LoneWolf = {
		name = "Lone Wolf",
		text = "Defenders with no other defender close by deal 45% more damage.",
		icon = "wolf",
		color = c(170, 180, 200),
		radius = 14,
		bonus = 0.45,
	},
	IronPhalanx = {
		name = "Iron Phalanx",
		text = "Defenders deal 7% more damage for every defender close by, up to 28%.",
		icon = "shield",
		color = c(150, 170, 200),
		radius = 14,
		bonus = 0.07,
		max = 4,
	},
	StormTotem = {
		name = "Storm Totem",
		text = "Lightning hits the strongest monster every 7 seconds.",
		icon = "bolt",
		color = c(90, 200, 255),
		every = 7,
		share = 0.3, -- of its full health
		bossShare = 0.03,
	},
	Hourglass = {
		name = "Cracked Hourglass",
		text = "Special attacks recharge 30% faster.",
		icon = "hourglass",
		color = c(230, 200, 140),
		factor = 0.7,
	},
	GiantSlayer = {
		name = "Giant Slayer",
		text = "Defenders deal 35% more damage to bosses.",
		icon = "skull",
		color = c(255, 90, 90),
		bonus = 0.35,
	},
	CrystalWrath = {
		name = "Crystal Wrath",
		text = "When a monster reaches the crystal, all others are thrown back.",
		icon = "crystal",
		color = c(80, 210, 255),
		studs = 14,
		hold = 1.2,
		cooldown = 10,
	},
	WarChest = {
		name = "War Chest",
		text = "A pile of coins, right now.",
		icon = "chest",
		color = c(255, 190, 60),
		perWave = 60, -- coins times the wave it was picked after
	},
}

return Relics
