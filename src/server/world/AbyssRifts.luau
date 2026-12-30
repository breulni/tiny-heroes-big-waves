-- The glowing cracks that tear the platform of The Abyss Gate apart: crimson in the west, cyan in the east.
-- They are flat beams on one invisible part, so the whole network costs a single part.
local Props = require(script.Parent.Props)

local Rifts = {}

local rgb = Color3.fromRGB
local STEP = 12 -- studs between two kinks
-- above the floor plates, below the road (0.075)
local Y = 0.05
local WALL = rgb(9, 8, 17)
local RIM = 0.45 -- studs of black edge, also where a crack is thin
-- The list below gives generous widths; this keeps the cracks quieter than the roads and the monsters.
local THIN = 0.6
local CRIMSON = { deep = rgb(104, 8, 32), glow = rgb(226, 48, 70) }
local CYAN = { deep = rgb(8, 66, 112), glow = rgb(60, 186, 226) }

-- { colour, width at the start, width at the end, points }. They stay clear of the pads and cross roads squarely.
local RIFTS = {
	-- the stream that runs from the great ring to the crystal
	{
		CYAN,
		12,
		2.6,
		{
			{ 0, -97 },
			{ -2, -87 },
			{ 1, -78 },
			{ 5, -62 },
			{ 3, -49 },
			{ 6, -37 },
			{ 7, -29 },
			{ 8, -17 },
			{ 8, -8 },
		},
	},
	{ CRIMSON, 9, 2.4, { { 0, 78 }, { -5, 62 }, { -3, 49 }, { -6, 37 }, { -7, 29 }, { -8, 17 }, { -8, 8 } } },
	{
		CRIMSON,
		8,
		2,
		{
			{ -132, -14 },
			{ -116, -6 },
			{ -102, -11 },
			{ -93, -1 },
			{ -82, -5 },
			{ -75, -9 },
			{ -67, -3 },
			{ -58, -5 },
			{ -50, -10 },
			{ -38, -6 },
			{ -24, -7.6 },
			{ -9, -7 },
		},
	},
	{
		CYAN,
		8,
		2,
		{
			{ 132, 14 },
			{ 116, 6 },
			{ 102, 12 },
			{ 92, 9 },
			{ 82, 9 },
			{ 75, 3 },
			{ 68, 8 },
			{ 58, 6 },
			{ 50, 10 },
			{ 39, 8 },
			{ 32, 14 },
			{ 23, 17 },
			{ 15, 15.5 },
			{ 8, 16 },
		},
	},
	{
		CRIMSON,
		5,
		2.2,
		{ { -76, -78 }, { -72, -64 }, { -75, -53 }, { -71, -39 }, { -66, -29 }, { -73, -19 }, { -75, -9 } },
	},
	{
		CRIMSON,
		4,
		2.2,
		{
			{ -50, -78 },
			{ -53, -67 },
			{ -51, -56 },
			{ -50, -41 },
			{ -44, -38 },
			{ -42, -27 },
			{ -40, -16 },
			{ -38, -6 },
		},
	},
	{ CRIMSON, 4.4, 2.2, { { -70, 78 }, { -68, 64 }, { -70, 50 }, { -69, 34 }, { -70, 14 }, { -67, -3 } } },
	{
		CRIMSON,
		4.4,
		2.2,
		{
			{ -40, 78 },
			{ -37, 64 },
			{ -40, 50 },
			{ -39, 38 },
			{ -47, 33 },
			{ -47, 22 },
			{ -48, 9 },
			{ -58, -5 },
		},
	},
	{ CRIMSON, 4.4, 2.2, { { -132, -34 }, { -117, -40 }, { -110, -31 }, { -108, -19 }, { -102, -11 } } },
	{
		CRIMSON,
		4.4,
		2.2,
		{ { -132, 40 }, { -118, 33 }, { -107, 37 }, { -105, 24 }, { -110, 10 }, { -116, -6 } },
	},
	{ CYAN, 5, 2.2, { { 76, 78 }, { 71, 64 }, { 73, 48 }, { 77, 38 }, { 79, 28 }, { 80, 18 }, { 82, 9 } } },
	{
		CYAN,
		4,
		2.2,
		{ { 50, 78 }, { 53, 67 }, { 51, 56 }, { 50, 41 }, { 45, 37 }, { 44, 26 }, { 42, 15 }, { 39, 8 } },
	},
	{
		CYAN,
		4.4,
		2.2,
		{
			{ 66, -78 },
			{ 69, -66 },
			{ 69, -55 },
			{ 74, -51 },
			{ 79, -44 },
			{ 78, -33 },
			{ 78, -20 },
			{ 75, 3 },
		},
	},
	{
		CYAN,
		4.4,
		2.2,
		{
			{ 38, -78 },
			{ 37, -64 },
			{ 39, -50 },
			{ 39, -37 },
			{ 44, -29 },
			{ 47, -19 },
			{ 50, -9 },
			{ 58, 6 },
		},
	},
	{ CYAN, 4.4, 2.2, { { 132, 34 }, { 117, 40 }, { 110, 31 }, { 108, 19 }, { 102, 12 } } },
	{ CYAN, 4.4, 2.2, { { 132, -40 }, { 118, -33 }, { 107, -37 }, { 105, -24 }, { 110, -10 }, { 116, 6 } } },
}

-- Cuts long stretches in pieces with a kink and an own width, so a crack never looks drawn with a ruler.
local function tear(rift, rng)
	local points = rift[4]
	local list = {}
	for i = 1, #points - 1 do
		local a = Vector3.new(points[i][1], 0, points[i][2])
		local b = Vector3.new(points[i + 1][1], 0, points[i + 1][2])
		local pieces = math.max(1, math.round((b - a).Magnitude / STEP))
		local side = (b - a).Unit:Cross(Vector3.yAxis)
		for k = 0, pieces - 1 do
			local kink = if k == 0 then 0 else rng:NextNumber(-0.9, 0.9)
			table.insert(list, a:Lerp(b, k / pieces) + side * kink)
		end
		if i == #points - 1 then
			table.insert(list, b)
		end
	end
	local widths = {}
	for i in list do
		local width = rift[2] + (rift[3] - rift[2]) * (i - 1) / (#list - 1)
		widths[i] = width * THIN * rng:NextNumber(0.75, 1.2)
	end
	return list, widths
end

-- One attachment per kink on the line `offset(i)` beside the middle of the crack, turned halfway into the bend so that
-- neighbouring beams meet without a gap.
local function joints(host, list, offset)
	local made = {}
	for i, point in list do
		local before = list[i - 1] or point * 2 - list[i + 1]
		local after = list[i + 1] or point * 2 - list[i - 1]
		local along = (after - before).Unit
		local across = along:Cross(Vector3.yAxis)
		local attachment = Instance.new("Attachment")
		-- a beam leaves along X and is as wide as Y
		attachment.CFrame =
			CFrame.fromMatrix(point + across * offset(i) + Vector3.new(0, Y, 0), along, across)
		attachment.Parent = host
		made[i] = attachment
	end
	return made
end

-- A strip of the crack between two lines, as shares of its width (-0.5 to 0.5, positive is south).
-- Strips lie side by side and never overlap: the engine sorts see-through beams by distance, so overlapping ones
-- would swap places while the camera moves.
local function strip(host, list, widths, from, to, rim, color, properties)
	-- one answer for the whole crack: a strip that changes sides at a kink would cross the others
	local south = if (list[#list] - list[1]):Cross(Vector3.yAxis).Z >= 0 then 1 else -1
	local made = joints(host, list, function(i)
		return ((from + to) / 2 * widths[i] + rim / 2) * south
	end)
	for i = 1, #made - 1 do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = made[i], made[i + 1]
		beam.Width0 = (to - from) * widths[i] + math.abs(rim)
		beam.Width1 = (to - from) * widths[i + 1] + math.abs(rim)
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Segments = 1
		beam.FaceCamera = false
		beam.LightInfluence = 0
		beam.LightEmission = 0
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(0)
		for key, value in properties or {} do
			beam[key] = value
		end
		beam.Parent = host
	end
end

function Rifts.build(ctx)
	local host = Props.part(ctx.ground, Vector3.one, CFrame.identity, WALL)
	host.Name = "Rifts"
	host.Transparency = 1
	host.CastShadow = false
	for _, rift in RIFTS do
		local list, widths = tear(rift, ctx.rng)
		local light = rift[1]
		-- The play camera looks from the south, so it sees the lit north wall of a chasm and not the south wall.
		strip(host, list, widths, -0.5, -0.3, -RIM, WALL)
		strip(host, list, widths, -0.3, 0.06, 0, light.deep)
		strip(host, list, widths, 0.06, 0.36, 0, light.glow)
		strip(host, list, widths, 0.36, 0.5, RIM, WALL)
	end
end

return Rifts
