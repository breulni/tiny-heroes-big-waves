-- Map layout as plain numbers {x, z} in studs around the arena centre, ground at y = 0.
-- Paths run from spawn to crystal. Monsters follow the lines exactly.
local Maps = {}

Maps.ORDER = { "SunnyVillage", "FrozenHarbor", "VolcanoPath" }
Maps.HALF_X = 78
Maps.HALF_Z = 48
Maps.PATH_WIDTH = 8
Maps.FLY_HEIGHT = 7
Maps.ARENA_SPACING = 1200

Maps.defs = {
	SunnyVillage = {
		name = "Sunny Village", index = 1,
		blurb = "One winding path. A gentle place to learn.",
		hpScale = 1,
		paths = {
			{ { -70, -25 }, { -30, -25 }, { -30, 20 }, { 5, 20 }, { 5, -20 }, { 40, -20 }, { 40, 15 }, { 66, 15 } },
		},
		slots = {
			{ -58, -16 }, { -46, -16 }, { -58, -34 }, { -46, -34 }, { -34, -34 }, { -39, -8 }, { -39, 4 }, { -39, 16 },
			{ -21, -20 }, { -21, -8 }, { -21, 4 }, { -14, 11 }, { -24, 29 }, { -12, 29 }, { 0, 29 },
			{ -4, 8 }, { -4, -4 }, { -4, -16 }, { 14, 18 }, { 14, 6 }, { 14, -8 }, { 12, -29 }, { 24, -29 }, { 36, -29 },
			{ 26, -11 }, { 31, 2 }, { 31, 14 }, { 49, -12 }, { 49, 2 }, { 58, 6 }, { 46, 24 }, { 58, 24 },
		},
		monsters = { basic = "Blobbin", fast = "Scamper", tank = "Stumpling", mini = "Grumblestump", final = "KingMossback" },
		crystal = { 66, 15 },
	},
	FrozenHarbor = {
		name = "Frozen Harbor", index = 2,
		blurb = "Two paths meet on the ice. Watch out for skaters.",
		hpScale = 1.12,
		paths = {
			{ { -70, -32 }, { -20, -32 }, { -20, 0 }, { 20, 0 }, { 20, -25 }, { 50, -25 }, { 50, 10 }, { 68, 10 } },
			{ { -70, 32 }, { -20, 32 }, { -20, 0 }, { 20, 0 }, { 20, -25 }, { 50, -25 }, { 50, 10 }, { 68, 10 } },
		},
		slots = {
			{ -60, -23 }, { -48, -23 }, { -36, -23 }, { -46, -41 }, { -32, -41 }, { -60, 23 }, { -48, 23 }, { -36, 23 },
			{ -46, 41 }, { -32, 41 }, { -29, -11 }, { -29, 0 }, { -29, 11 }, { -11, -28 }, { -11, -16 }, { -11, 28 }, { -11, 16 },
			{ 0, 9 }, { 12, 9 }, { 0, -9 }, { 11, -12 }, { 11, -25 }, { 24, 9 }, { 29, -4 }, { 29, -16 }, { 26, -34 }, { 38, -34 }, { 50, -34 },
			{ 41, -14 }, { 41, 0 }, { 59, -18 }, { 59, -4 }, { 47, 19 }, { 59, 19 },
		},
		monsters = { basic = "SnowLump", fast = "SkaterCrab", tank = "IceBrute", mini = "WalrusWarden", final = "FrozenAdmiral" },
		crystal = { 68, 10 },
	},
	VolcanoPath = {
		name = "Volcano Path", index = 3,
		blurb = "A short path, thick armor and wings of ash.",
		hpScale = 1.1,
		paths = {
			{ { -65, -20 }, { -20, -20 }, { -20, 20 }, { 25, 20 }, { 25, -6 }, { 62, -6 } },
		},
		slots = {
			{ -56, -11 }, { -44, -11 }, { -32, -11 }, { -56, -29 }, { -44, -29 }, { -32, -29 }, { -20, -29 }, { -11, -22 },
			{ -29, 1 }, { -29, 13 }, { -29, 25 }, { -11, -10 }, { -11, 2 }, { -1, 11 }, { 11, 11 }, { -16, 29 }, { -4, 29 }, { 8, 29 }, { 20, 29 },
			{ 16, 0 }, { 16, -12 }, { 28, -15 }, { 34, 14 }, { 34, 3 }, { 46, 3 }, { 40, -15 }, { 52, -15 }, { 58, 3 },
		},
		monsters = { basic = "CinderBug", fast = "AshBat", tank = "MagmaShell", mini = "LavaGolem", final = "QueenIgnara" },
		crystal = { 62, -6 },
	},
}

function Maps.get(mapId)
	return type(mapId) == "string" and Maps.defs[mapId] or nil
end

return Maps
