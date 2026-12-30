-- The glowing cracks that tear the platform of The Abyss Gate apart: crimson in the west, cyan in the east.
-- They are flat beams on one invisible part, so the whole network costs a single part and flows by itself.
local Props = require(script.Parent.Props)

local Rifts = {}

local rgb = Color3.fromRGB
local STEP = 12 -- studs between two kinks
-- above the ground and its stains, below the road (0.075)
local WALL_Y, GLOW_Y, FLOW_Y = 0.052, 0.06, 0.066
local WALL = rgb(9, 8, 17)
local CRIMSON = { glow = rgb(255, 26, 66), hot = rgb(255, 150, 132) }
local CYAN = { glow = rgb(16, 188, 255), hot = rgb(188, 250, 255) }

-- { colour, width at the start, width at the end, points }. They stay clear of the pads and cross roads squarely.
local MAIN = {
	-- the stream that runs from the great ring to the crystal
	{ CYAN, 13, 3, { { 0, -78 }, { 5, -62 }, { 1, -49 }, { 6, -37 }, { 9, -27 }, { 8, -17 }, { 8, -8 } } },
	{ CRIMSON, 11, 3, { { 0, 78 }, { -5, 62 }, { -1, 49 }, { -6, 37 }, { -9, 27 }, { -8, 17 }, { -8, 8 } } },
	{
		CRIMSON,
		10,
		2.4,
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
		10,
		2.4,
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
			{ 24, 16 },
			{ 20, 11 },
			{ 18, 7 },
			{ 9, 7 },
		},
	},
}
local BRANCHES = {
	{ CRIMSON, 7, 3, { { -76, -78 }, { -72, -64 }, { -75, -53 }, { -71, -39 }, { -66, -29 }, { -73, -19 }, { -75, -9 } } },
	{ CRIMSON, 5, 3, { { -50, -78 }, { -53, -67 }, { -51, -56 }, { -50, -41 }, { -44, -38 }, { -42, -27 }, { -40, -16 }, { -38, -6 } } },
	{ CRIMSON, 6, 3, { { -70, 78 }, { -68, 64 }, { -70, 50 }, { -69, 34 }, { -70, 14 }, { -67, -3 } } },
	{ CRIMSON, 6, 3, { { -40, 78 }, { -37, 64 }, { -40, 50 }, { -39, 38 }, { -47, 33 }, { -47, 22 }, { -48, 9 }, { -58, -5 } } },
	{ CRIMSON, 6, 3, { { -132, -34 }, { -117, -40 }, { -110, -31 }, { -108, -19 }, { -102, -11 } } },
	{ CRIMSON, 6, 3, { { -132, 40 }, { -118, 33 }, { -107, 37 }, { -105, 24 }, { -110, 10 }, { -116, -6 } } },
	{ CYAN, 7, 3, { { 76, 78 }, { 71, 64 }, { 73, 48 }, { 77, 38 }, { 79, 28 }, { 80, 18 }, { 82, 9 } } },
	{ CYAN, 5, 3, { { 50, 78 }, { 53, 67 }, { 51, 56 }, { 50, 41 }, { 45, 37 }, { 44, 26 }, { 42, 15 }, { 39, 8 } } },
	{ CYAN, 6, 3, { { 66, -78 }, { 69, -66 }, { 69, -55 }, { 74, -51 }, { 79, -44 }, { 78, -33 }, { 78, -20 }, { 75, 3 } } },
	{ CYAN, 6, 3, { { 38, -78 }, { 37, -64 }, { 39, -50 }, { 39, -37 }, { 44, -29 }, { 47, -19 }, { 50, -9 }, { 58, 6 } } },
	{ CYAN, 6, 3, { { 132, 34 }, { 117, 40 }, { 110, 31 }, { 108, 19 }, { 102, 12 } } },
	{ CYAN, 6, 3, { { 132, -40 }, { 118, -33 }, { 107, -37 }, { 105, -24 }, { 110, -10 }, { 116, 6 } } },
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
		widths[i] = width * rng:NextNumber(0.75, 1.2)
	end
	return list, widths
end

-- One attachment per kink, turned halfway into the bend so that neighbouring beams meet without a gap.
local function joints(host, list, y, shift, widths)
	local made = {}
	for i, point in list do
		local before = list[i - 1] or point * 2 - list[i + 1]
		local after = list[i + 1] or point * 2 - list[i - 1]
		local along = (after - before).Unit
		local attachment = Instance.new("Attachment")
		-- a beam leaves along X and is as wide as Y
		attachment.CFrame = CFrame.fromMatrix(
			point + Vector3.new(0, y, widths[i] * shift),
			along,
			along:Cross(Vector3.yAxis)
		)
		attachment.Parent = host
		made[i] = attachment
	end
	return made
end

local function ribbon(host, made, widths, share, extra, properties)
	for i = 1, #made - 1 do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = made[i], made[i + 1]
		beam.Width0, beam.Width1 = widths[i] * share + extra, widths[i + 1] * share + extra
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Segments = 1
		beam.FaceCamera = false
		beam.LightInfluence = 0
		beam.LightEmission = 0
		beam.Transparency = NumberSequence.new(0)
		for key, value in properties do
			beam[key] = value
		end
		beam.Parent = host
	end
end

function Rifts.build(ctx)
	local host = Props.part(ctx.ground, Vector3.one, CFrame.new(0, -1, 0), WALL)
	host.Name = "Rifts"
	host.Transparency = 1
	host.CastShadow = false
	local function crack(rift, main)
		local list, widths = tear(rift, ctx.rng)
		-- The play camera looks from the south, so it sees the north wall of a chasm: the glow sits lower.
		ribbon(host, joints(host, list, WALL_Y + 1, -0.06, widths), widths, 1, 1.2, { Color = ColorSequence.new(WALL) })
		local deep = joints(host, list, GLOW_Y + 1, 0.08, widths)
		ribbon(host, deep, widths, 0.62, 0, { Color = ColorSequence.new(rift[1].glow), Brightness = 1.4 })
		if main then
			local flow = joints(host, list, FLOW_Y + 1, 0.12, widths)
			ribbon(host, flow, widths, 0.4, 0, {
				Color = ColorSequence.new(rift[1].hot),
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				TextureMode = Enum.TextureMode.Static,
				TextureLength = 9,
				TextureSpeed = -0.35,
				LightEmission = 1,
				Brightness = 2,
			})
		end
	end
	for _, rift in BRANCHES do
		crack(rift, false)
	end
	for _, rift in MAIN do
		crack(rift, true)
	end
end

return Rifts
