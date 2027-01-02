-- Every icon as a few flat facets on a 64 x 64 grid, light from the top left. Pure data: Icons.luau draws it.
-- fill tone points, disc tone centre radius, line tone width points, ring tone width centre radius.
-- Capitals belong to the silhouette and get a dark outline, small letters are facets on top of it.
-- Tones m, l, d are the icon's own colour, lighter and darker; the rest is named in PALETTE.
local IconArt = {}

IconArt.PALETTE = {
	ink = "0e0f16",
	white = "f4f0e4",
	gold = "e0a240",
	goldL = "ffdc84",
	goldD = "8f5a1c",
	steel = "8e9ab0",
	steelL = "d6deea",
	steelD = "4c5468",
	wood = "7a4a28",
	woodL = "a56c3c",
	woodD = "452716",
	bone = "e2d6bc",
	boneL = "fbf3de",
	boneD = "a08f74",
	red = "c4303a",
	redL = "ee6058",
	redD = "701a28",
	ember = "ff6a28",
	emberL = "ffb84a",
	ice = "50c8ff",
	iceL = "c8f2ff",
	iceD = "1f6ca8",
}

local function join(points)
	local text = {}
	for i = 1, #points, 2 do
		table.insert(text, string.format("%.1f,%.1f", points[i], points[i + 1]))
	end
	return table.concat(text, " ")
end

-- Turns a list of layers around the middle of the grid.
local function turned(degrees, layers)
	local sin, cos = math.sin(math.rad(degrees)), math.cos(math.rad(degrees))
	local result = {}
	for i, layer in layers do
		result[i] = string.gsub(layer, "(%-?[%d%.]+),(%-?[%d%.]+)", function(x, y)
			local dx, dy = tonumber(x) :: number - 32, tonumber(y) :: number - 32
			return string.format("%.1f,%.1f", 32 + dx * cos - dy * sin, 32 + dx * sin + dy * cos)
		end)
	end
	return result
end

local function mirrored(layer)
	return (
		string.gsub(layer, "(%-?[%d%.]+),", function(x)
			return string.format("%.1f,", 64 - (tonumber(x) :: number))
		end)
	)
end

local function joined(...)
	local result = {}
	for _, layers in { ... } do
		table.move(layers, 1, #layers, #result + 1, result)
	end
	return result
end

local function starFacets(points, outer, inner, middleY)
	local rim = {}
	for i = 0, points * 2 - 1 do
		local angle = math.pi * i / points - math.pi / 2
		local radius = if i % 2 == 0 then outer else inner
		table.insert(rim, { 32 + math.cos(angle) * radius, middleY + math.sin(angle) * radius })
	end
	local layers, outline = {}, {}
	for i, point in rim do
		table.insert(outline, point[1])
		table.insert(outline, point[2])
		local after = rim[i % #rim + 1]
		if i % 2 == 0 then
			table.insert(layers, "fill l " .. join({ 32, middleY, point[1], point[2], after[1], after[2] }))
		end
	end
	return joined({ "FILL d " .. join(outline) }, layers)
end

local function gear()
	local teeth = {}
	for i = 0, 7 do
		local x, y = math.cos(math.pi * i / 4), math.sin(math.pi * i / 4)
		teeth[i + 1] = "LINE m 10 " .. join({ 32 + x * 18, 32 + y * 18, 32 + x * 25, 32 + y * 25 })
	end
	return joined(teeth, { "DISC m 32,32 21", "disc d 32,33 19", "disc m 32,31 18", "disc ink 32,32 9" })
end

local function snowflake()
	local arm = { "LINE m 5 32,32 32,4", "LINE m 4 23,8 32,17 41,8", "LINE l 3 26,20 32,26 38,20" }
	local layers = {}
	for i = 0, 5 do
		layers = joined(layers, turned(i * 60, arm))
	end
	return joined(layers, { "FILL white 32,25 38,29 38,36 32,40 26,36 26,29" })
end

local SWORD = {
	"FILL steel 32,-4 37,4 37,42 27,42 27,4",
	"fill steelL 32,-4 32,42 27,42 27,4",
	"LINE gold 5 20,43 44,43",
	"LINE wood 5 32,46 32,58",
	"DISC gold 32,61 4",
}

-- icons[name] = { colour, layers }
IconArt.icons = {
	coin = {
		"ffbe46",
		{
			"DISC goldD 32,34 28",
			"disc m 32,31 28",
			"disc d 32,31 21",
			"disc l 32,33 20",
			"fill m 32,16 44,32 32,50 20,32",
			"fill goldD 32,16 44,32 32,50",
		},
	},
	star = { "ffb428", starFacets(5, 31, 13, 34) },
	ticket = {
		"6e9a44",
		turned(-18, {
			"FILL m 3,16 61,16 61,26 56,32 61,38 61,48 3,48 3,38 8,32 3,26",
			"fill l 3,16 61,16 61,20 3,20",
			"fill d 3,44 61,44 61,48 3,48",
			"line ink 2 44,21 44,27",
			"line ink 2 44,31 44,37",
			"line ink 2 44,41 44,44",
			"fill goldL 26,22 34,32 26,42 18,32",
			"fill gold 26,22 34,32 26,42",
		}),
	},
	heart = {
		"c8323a",
		{
			"FILL m 32,60 5,32 3,19 11,7 23,6 32,15 41,6 53,7 61,19 59,32",
			"fill l 32,15 23,6 11,7 3,19 5,32 18,24",
			"fill d 32,60 59,32 61,19 53,7 46,26",
		},
	},
	team = {
		"a9b4c8",
		{
			"FILL red 26,1 38,1 41,14 23,14",
			"FILL m 32,7 47,13 54,30 51,50 38,61 26,61 13,50 10,30 17,13",
			"fill l 32,7 17,13 10,30 13,50 26,61 26,36 20,28",
			"fill d 32,7 47,13 54,30 51,50 38,61 38,36 44,28",
			"fill ink 15,27 49,27 47,35 36,35 36,56 28,56 28,35 17,35",
			"line goldL 3 32,8 32,25",
		},
	},
	summon = {
		"50c8ff",
		{
			"RING gold 5 32,32 27",
			"FILL m 32,1 39,25 63,32 39,39 32,63 25,39 1,32 25,25",
			"fill l 32,1 32,32 25,25",
			"fill l 1,32 32,32 25,25",
			"fill d 32,63 32,32 39,39",
			"fill d 63,32 32,32 39,39",
			"disc white 32,32 6",
		},
	},
	shop = {
		"8a5630",
		{
			"FILL m 20,8 32,12 44,8 40,20 24,20",
			"FILL m 23,20 41,20 55,40 52,55 42,61 22,61 12,55 9,40",
			"fill l 23,20 32,20 24,38 22,61 12,55 9,40",
			"fill d 41,20 55,40 52,55 42,61 44,40",
			"LINE gold 5 22,20 42,20",
			"disc goldD 32,43 11",
			"disc goldL 32,42 9",
			"fill gold 32,36 37,42 32,49 27,42",
		},
	},
	pass = {
		"b02c36",
		{
			"LINE gold 5 5,7 59,7",
			"FILL m 11,9 53,9 53,60 32,47 11,60",
			"fill l 11,9 20,9 20,54 11,60",
			"fill d 44,9 53,9 53,60 44,54",
			"fill goldL 32,14 41,27 32,42 23,27",
			"fill gold 32,14 41,27 32,42",
		},
	},
	endless = {
		"9660ff",
		{
			"LINE m 8 32,32 24,22 13,20 6,28 6,36 13,44 24,42 32,32 40,22 51,20 58,28 58,36 51,44 40,42 32,32",
			"line l 3 31,30 24,21 13,19 6,27",
			"line l 3 34,28 41,21 51,19 57,25",
		},
	},
	play = { "f4f0e4", { "FILL m 12,4 60,32 12,60", "fill d 12,60 60,32 26,32" } },
	speed = {
		"f4f0e4",
		{
			"FILL m 4,9 34,32 4,55",
			"FILL m 30,9 61,32 30,55",
			"fill d 4,55 34,32 14,32",
			"fill d 30,55 61,32 41,32",
		},
	},
	leave = {
		"f4f0e4",
		{
			"FILL woodD 6,61 6,18 16,5 28,5 38,18 38,61",
			"fill wood 11,61 11,20 18,10 22,10 22,61",
			"FILL m 30,28 44,28 44,17 62,34 44,51 44,40 30,40",
			"fill d 30,40 44,40 44,51 62,34 30,34",
		},
	},
	lock = {
		"e0a240",
		{
			"LINE steel 7 20,32 20,17 26,8 38,8 44,17 44,32",
			"FILL m 9,29 55,29 55,55 48,61 16,61 9,55",
			"fill l 9,29 22,29 18,61 16,61 9,55",
			"fill d 44,29 55,29 55,55 48,61 44,61",
			"disc ink 32,41 5",
			"fill ink 30,41 34,41 36,54 28,54",
		},
	},
	sound = {
		"f4f0e4",
		{
			"FILL m 4,22 15,22 32,7 32,57 15,42 4,42",
			"fill d 4,42 15,42 32,57 32,32 4,32",
			"LINE m 5 41,23 45,32 41,41",
			"LINE m 5 50,14 57,32 50,50",
		},
	},
	muted = {
		"a8a6b0",
		{
			"FILL m 4,22 15,22 32,7 32,57 15,42 4,42",
			"fill d 4,42 15,42 32,57 32,32 4,32",
			"LINE red 7 42,23 59,41",
			"LINE red 7 59,23 42,41",
		},
	},
	check = {
		"7ed060",
		{ "FILL m 3,33 12,24 25,37 52,8 61,17 25,57", "fill d 3,33 25,57 61,17 57,13 25,46" },
	},
	close = {
		"f4f0e4",
		{
			"FILL m 16,6 32,22 48,6 58,16 42,32 58,48 48,58 32,42 16,58 6,48 22,32 6,16",
			"fill d 6,48 16,58 32,42 48,58 58,48 42,32 32,34 22,32",
		},
	},
	menu = { "d8c9a4", gear() },
	walk = {
		"a56c3c",
		{
			"FILL m 18,4 41,4 41,33 58,43 60,55 14,55 17,34",
			"fill l 18,4 27,4 27,34 24,55 14,55 17,34",
			"LINE gold 6 17,8 42,8",
			"LINE steelD 6 13,58 60,58",
			"line boneD 3 34,22 42,22",
			"line boneD 3 34,30 43,30",
		},
	},
	map = {
		"dcc79a",
		{
			"FILL m 3,14 22,6 42,14 61,6 61,50 42,58 22,50 3,58",
			"fill d 22,6 42,14 42,58 22,50",
			"line redD 4 10,44 20,34 30,38 42,24",
			"line red 4 47,16 55,24",
			"line red 4 55,16 47,24",
		},
	},
	swords = { "8e9ab0", joined(turned(-40, SWORD), turned(40, SWORD)) },
	-- Diagonal cut with a trail: STRIKE.
	strike = {
		"ff6a28",
		joined(
			{ "FILL m 3,42 14,20 34,6 58,3 38,15 25,28 18,46", "fill l 8,36 18,20 36,9 58,3 32,12 17,28" },
			turned(42, SWORD)
		),
	},
	up = {
		"ffbe46",
		{
			"FILL m 32,2 60,31 44,31 44,61 20,61 20,31 4,31",
			"fill l 32,2 32,61 20,61 20,31 4,31",
			"fill d 40,31 44,31 44,61 40,61",
		},
	},
	target = {
		"ff6a28",
		{
			"RING m 6 32,32 20",
			"LINE m 6 32,2 32,16",
			"LINE m 6 32,48 32,62",
			"LINE m 6 2,32 16,32",
			"LINE m 6 48,32 62,32",
			"DISC goldL 32,32 5",
		},
	},
	flag = {
		"c8323a",
		{
			"LINE wood 6 14,5 14,61",
			"FILL m 17,7 58,12 46,23 58,36 17,38",
			"fill l 17,7 58,12 54,16 17,14",
			"fill d 17,30 52,30 58,36 17,38",
		},
	},
	clock = {
		"e2d6bc",
		{ "DISC goldD 32,32 29", "disc m 32,32 23", "line ink 4 32,32 32,16", "line ink 4 32,32 43,38" },
	},
	horn = {
		"e2d6bc",
		{
			"FILL m 3,8 9,4 14,18 22,27 32,29 41,23 46,4 63,27 56,40 42,47 28,46 15,37 6,23",
			"fill l 3,8 9,4 14,18 22,27 32,29 38,25 40,31 28,35 15,28 7,18",
			"FILL woodD 45,2 53,6 61,17 64,29 56,24 48,14",
			"line gold 5 33,30 34,46",
			"line gold 4 17,23 11,31",
		},
	},
	bow = {
		"82dc64",
		{
			"LINE wood 7 16,4 34,10 46,24 48,40 40,56 30,62",
			"LINE m 2 16,4 30,62",
			"LINE m 4 4,44 54,20",
			"FILL m 62,16 48,16 53,28",
			"LINE m 5 4,44 12,34",
			"LINE m 5 4,44 16,46",
		},
	},
	hammer = {
		"ffce5a",
		turned(35, {
			"LINE wood 7 32,20 32,64",
			"FILL steel 8,4 56,4 60,10 60,24 56,30 8,30 4,24 4,10",
			"fill steelL 8,4 56,4 60,10 4,10",
			"fill steelD 4,24 60,24 56,30 8,30",
			"fill m 26,4 38,4 38,30 26,30",
			"fill l 26,4 38,4 38,10 26,10",
			"DISC goldL 32,62 4",
		}),
	},
	firebolt = {
		"7896ff",
		{
			"FILL d 3,58 20,30 30,44",
			"FILL d 14,62 30,38 40,50",
			"DISC m 42,23 20",
			"disc l 40,21 14",
			"disc white 38,19 7",
			"line l 4 8,54 26,37",
		},
	},
	sun = {
		"ffce5a",
		joined(
			{ "RING d 4 32,32 29" },
			starFacets(8, 27, 14, 32),
			{ "DISC l 32,32 10", "disc white 31,31 6" }
		),
	},
	meteor = {
		"ff6a28",
		{
			"FILL m 62,2 54,34 40,52 14,50 12,24 30,10",
			"fill emberL 58,6 46,32 34,44 20,42 20,28 34,16",
			"DISC woodD 23,41 18",
			"disc wood 21,39 14",
			"disc emberL 17,36 4",
			"disc emberL 28,44 5",
			"disc emberL 19,48 3",
		},
	},
	amulet = {
		"9678ff",
		{
			"RING gold 5 32,20 17",
			"FILL goldD 32,26 50,42 32,63 14,42",
			"fill m 32,31 45,42 32,57 19,42",
			"fill l 32,31 32,42 19,42",
			"fill d 32,57 45,42 32,42",
		},
	},
	arrows = {
		"82dc64",
		{
			"LINE m 5 12,4 12,38",
			"FILL m 4,34 20,34 12,50",
			"LINE m 5 32,14 32,46",
			"FILL m 24,42 40,42 32,60",
			"LINE m 5 52,2 52,34",
			"FILL m 44,30 60,30 52,46",
		},
	},
	quake = {
		"ff6a28",
		{
			"FILL m 32,4 40,34 24,34",
			"FILL m 12,16 24,40 10,42",
			"FILL m 52,16 54,42 40,40",
			"LINE m 5 4,48 22,46 32,54 44,46 60,48",
			"LINE m 4 32,54 28,62",
		},
	},
	-- FIGHT: a warrior's mask, half of it lit by the player's crystal.
	become = {
		"e0a240",
		{
			"FILL m 32,2 50,8 60,3 57,30 48,48 32,62 16,48 7,30 4,3 14,8",
			"fill l 32,2 14,8 4,3 7,30 16,48 32,62",
			"fill d 32,20 37,40 32,62 48,48 57,30 60,3 50,8 40,14",
			"fill ink 12,24 28,30 26,38 16,35",
			"fill ink 52,24 36,30 38,38 48,35",
			"fill iceL 16,29 26,32 24,35 18,33",
			"fill iceL 48,29 38,32 40,35 46,33",
			"fill ink 24,47 40,47 32,52",
		},
	},
	chains = {
		"aab4c6",
		turned(-35, {
			"LINE m 6 4,24 18,24 22,32 18,40 4,40 0,32 4,24",
			"LINE m 6 46,24 60,24 64,32 60,40 46,40 42,32 46,24",
			"LINE l 6 18,32 46,32",
		}),
	},
	-- Relics
	flame = {
		"ff6a28",
		{
			"FILL m 34,1 38,13 48,22 55,34 55,46 47,57 36,63 25,62 14,55 9,43 12,30 19,21 21,30 27,22 28,11",
			"fill d 34,1 38,13 48,22 55,34 55,46 47,57 36,63 44,46 41,28",
			"fill emberL 33,22 39,33 45,42 43,53 35,61 27,60 19,51 19,42 24,36 27,42 31,34",
			"fill boneL 32,41 38,50 35,59 29,59 26,51",
		},
	},
	-- Few pieces and no outline, because these move: the fire around the War Cry button.
	ember = {
		"ff6a28",
		{
			"fill m 31,0 39,13 37,26 47,17 55,38 49,56 32,64 15,56 9,38 18,22 23,32 29,18",
			"fill emberL 31,11 35,25 36,36 45,29 48,40 32,60 16,40 18,32 25,40 28,24",
		},
	},
	snow = { "8edcff", snowflake() },
	axe = {
		"b8c2d2",
		turned(28, {
			"LINE wood 6 32,2 32,64",
			"FILL m 29,13 10,3 0,20 10,41 29,31",
			"FILL m 35,13 54,3 64,20 54,41 35,31",
			"fill steelL 10,3 0,20 10,41 11,21",
			"fill steelD 29,13 11,21 10,3",
			"fill red 54,3 64,20 54,41 53,21",
			"fill steelD 35,31 53,21 54,41",
			"LINE gold 9 32,15 32,29",
		}),
	},
	drum = {
		"a8342e",
		{
			"FILL m 7,24 57,24 52,55 42,61 22,61 12,55",
			"fill l 7,24 20,28 22,61 12,55",
			"fill d 57,24 44,28 42,61 52,55",
			"line gold 3 9,32 21,56 32,32 43,56 55,32",
			"FILL bone 7,23 18,15 46,15 57,23 46,31 18,31",
			"fill boneL 7,23 18,15 46,15 32,23",
			"LINE woodL 5 6,3 27,20",
			"LINE woodL 5 58,3 37,20",
			"DISC goldL 28,21 5",
			"DISC goldL 36,21 5",
		},
	},
	eye = {
		"78dc8c",
		{
			"FILL bone 1,34 14,21 32,15 50,21 63,34 50,47 32,53 14,47",
			"disc ink 32,34 16",
			"disc m 32,34 14",
			"disc l 30,31 9",
			"fill ink 32,20 37,34 32,48 27,34",
			"disc white 26,28 3",
			"FILL d 1,32 6,18 20,8 32,5 44,8 58,18 63,32 48,21 32,16 16,21",
			"fill m 1,32 6,18 20,8 32,5 32,9 18,14",
		},
	},
	fangs = {
		"a050dc",
		{
			"FILL bone 9,12 27,12 26,34 20,52 14,62 9,44 7,26",
			"FILL bone 55,12 37,12 38,34 44,52 50,62 55,44 57,26",
			"fill boneD 27,12 26,34 20,52 14,62 18,34",
			"fill boneD 55,12 57,26 55,44 50,62 48,34",
			"FILL m 1,3 63,3 61,13 50,17 38,13 32,20 26,13 14,17 3,13",
			"fill l 1,2 63,2 62,7 2,7",
			"disc redL 14,58 3",
			"disc redL 50,58 3",
		},
	},
	wolf = {
		"7c879c",
		{
			"FILL m 7,1 23,14 41,14 57,1 59,34 47,44 40,61 24,61 17,44 5,34",
			"fill l 7,1 23,14 32,14 32,34 20,36 5,34",
			"fill d 57,1 59,34 47,44 40,61 38,40 46,20",
			"fill ink 11,9 20,17 12,24",
			"fill ink 53,9 44,17 52,24",
			"fill steelL 25,37 39,37 38,54 32,60 26,54",
			"fill emberL 14,27 28,34 18,36",
			"fill emberL 50,27 36,34 46,36",
			"fill ink 26,49 38,49 32,56",
		},
	},
	shield = {
		"7488a8",
		{
			"FILL gold 32,1 58,9 58,32 49,49 32,63 15,49 6,32 6,9",
			"fill goldD 32,1 58,9 58,32 49,49 32,63",
			"fill l 32,8 13,14 13,31 20,45 32,55",
			"fill d 32,8 51,14 51,31 44,45 32,55",
			"fill goldL 32,17 40,30 32,45 24,30",
			"fill gold 32,17 40,30 32,45",
		},
	},
	bolt = {
		"50c8ff",
		{
			"FILL m 37,0 9,36 26,36 19,64 55,25 36,25 47,0",
			"fill l 37,0 9,36 18,36 47,0",
			"fill d 19,64 55,25 46,25",
		},
	},
	hourglass = {
		"e6c88c",
		{
			"FILL iceD 15,9 49,9 47,20 37,32 47,44 49,55 15,55 17,44 27,32 17,20",
			"fill ice 15,9 24,9 24,20 31,32 24,44 24,55 15,55 17,44 27,32 17,20",
			"fill m 20,19 44,19 34,31 30,31",
			"fill m 18,54 46,54 42,46 32,38 22,46",
			"line m 3 32,30 32,40",
			"line white 2 42,12 36,18 41,23",
			"LINE gold 8 11,6 53,6",
			"LINE gold 8 11,58 53,58",
			"line goldL 3 11,4 53,4",
			"line goldL 3 11,56 53,56",
		},
	},
	skull = {
		"e2d6bc",
		{
			"FILL m 19,47 45,47 43,61 21,61",
			"FILL m 32,3 48,7 58,20 57,35 48,43 46,51 18,51 16,43 7,35 6,20 16,7",
			"fill l 32,3 16,7 6,20 7,35 16,24",
			"fill d 32,3 48,7 58,20 57,35 48,43 46,51 40,51 50,30",
			"fill ink 11,25 28,30 27,40 15,39",
			"fill ink 53,25 36,30 37,40 49,39",
			"fill ember 17,31 26,34 20,37",
			"fill ember 47,31 38,34 44,37",
			"fill ink 32,39 36,47 28,47",
			"line ink 2 27,52 27,61",
			"line ink 2 32,52 32,61",
			"line ink 2 37,52 37,61",
		},
	},
	crystal = {
		"50c8ff",
		{
			"FILL iceD 9,28 17,38 17,53 9,61 2,52 2,37",
			"FILL iceD 55,28 62,37 62,52 55,61 47,53 47,38",
			"fill ice 9,28 9,61 2,52 2,37",
			"fill ice 55,28 55,61 47,53 47,38",
			"FILL m 32,0 48,18 48,45 32,64 16,45 16,18",
			"fill l 32,0 37,20 37,44 32,64 26,44 26,20",
			"fill d 32,0 48,18 48,45 32,64 37,44 37,20",
		},
	},
	chest = {
		"7a4a28",
		{
			"FILL m 5,30 59,30 57,60 7,60",
			"fill d 40,30 59,30 57,60 40,60",
			"FILL m 4,27 8,12 18,5 46,5 56,12 60,27",
			"fill l 4,27 8,12 18,5 46,5 50,8 16,12",
			"line emberL 5 6,29 58,29",
			"line gold 5 15,9 14,58",
			"line gold 5 49,9 50,58",
			"line gold 4 7,58 57,58",
			"FILL goldL 25,21 39,21 39,38 32,44 25,38",
			"disc ink 32,29 3",
			"fill ink 31,29 33,29 34,37 30,37",
		},
	},
}

-- The boss marker: the skull with horns behind it.
local horn, shine = "FILL redD 5,24 0,0 24,8 20,20", "fill red 5,24 0,0 11,12"
IconArt.icons.boss = {
	"e2d6bc",
	joined({ horn, shine, mirrored(horn), mirrored(shine) }, IconArt.icons.skull[2]),
}
IconArt.icons.daily = IconArt.icons.chest

-- A watchtower: "your defenders".
IconArt.icons.tower = {
	"aab4c6",
	{
		"FILL m 12,5 22,5 22,13 27,13 27,5 37,5 37,13 42,13 42,5 52,5 52,22 12,22",
		"FILL d 17,22 47,22 50,60 14,60",
		"fill m 17,22 32,22 32,60 14,60",
		"fill l 12,5 22,5 22,10 12,10",
		"fill ink 27,60 27,46 32,40 37,46 37,60",
		"line d 3 13,21 51,21",
	},
}
-- Roots that grab a defender.
IconArt.icons.roots = {
	"8fbf5a",
	{
		"LINE m 7 10,62 18,44 14,28 24,18",
		"LINE m 7 32,62 30,42 38,28 32,6",
		"LINE m 7 54,62 46,46 52,30 42,20",
		"LINE d 5 18,44 30,42 46,46",
		"line l 3 14,28 8,18",
		"line l 3 38,28 48,14",
	},
}
-- A sandstorm.
IconArt.icons.storm = {
	"e0b060",
	{
		"LINE m 7 6,16 40,16 48,10",
		"LINE l 7 12,30 54,30 60,36",
		"LINE m 7 4,44 44,44 52,50",
		"LINE d 7 16,57 38,57",
	},
}

return IconArt
