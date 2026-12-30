-- Monster types. hp is a multiplier on the wave's base health.
-- armor = share of damage removed, leak = lives lost at the crystal, bounty = coin multiplier.
return {
	-- Sunny Village
	Blobbin = { name = "Blobbin", hp = 1, speed = 6.5, armor = 0, leak = 1, bounty = 1, size = 1 },
	Scamper = { name = "Scamper", hp = 0.6, speed = 10, armor = 0, leak = 1, bounty = 0.9, size = 0.8 },
	Stumpling = { name = "Stumpling", hp = 2.4, speed = 5.4, armor = 0, leak = 1, bounty = 1.8, size = 1.3 },
	Grumblestump = { name = "Grumblestump", hp = 6.5, speed = 5.2, armor = 0, leak = 5, bounty = 9, size = 2.4, boss = "mini" },
	KingMossback = { name = "Old King Mossback", hp = 13, speed = 3.9, armor = 0.1, leak = 999, bounty = 20, size = 4, boss = "final" },
	-- Frozen Harbor
	SnowLump = { name = "Snow Lump", hp = 1.1, speed = 6.5, armor = 0, leak = 1, bounty = 1, size = 1 },
	SkaterCrab = { name = "Skater Crab", hp = 0.65, speed = 12, armor = 0, leak = 1, bounty = 0.9, size = 0.8 },
	IceBrute = { name = "Ice Brute", hp = 2.4, speed = 5, armor = 0.15, leak = 1, bounty = 1.8, size = 1.4 },
	WalrusWarden = { name = "Walrus Warden", hp = 6, speed = 5.4, armor = 0.1, leak = 5, bounty = 9, size = 2.5, boss = "mini" },
	FrozenAdmiral = { name = "The Frozen Admiral", hp = 12, speed = 4, armor = 0.15, leak = 999, bounty = 20, size = 4, boss = "final" },
	-- Volcano Path
	CinderBug = { name = "Cinder Bug", hp = 1, speed = 7, armor = 0, leak = 1, bounty = 1, size = 0.9 },
	MagmaShell = { name = "Magma Shell", hp = 1.7, speed = 4.8, armor = 0.45, leak = 1, bounty = 1.7, size = 1.2 },
	AshBat = { name = "Ash Bat", hp = 0.75, speed = 8, armor = 0, leak = 1, bounty = 1.1, size = 0.9, flying = true },
	LavaGolem = { name = "Lava Golem", hp = 5, speed = 4.8, armor = 0.35, leak = 5, bounty = 9, size = 2.5, boss = "mini" },
	QueenIgnara = { name = "Volcano Queen Ignara", hp = 10, speed = 3.7, armor = 0.25, leak = 999, bounty = 20, size = 4, boss = "final" },
}
