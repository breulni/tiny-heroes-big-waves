-- The glowing cracks that tear the platform of The Abyss Gate apart: violet in the west, cyan in the east.
-- They are flat beams on one invisible part, so the whole network costs a single part.
local Data = require(game:GetService("ReplicatedStorage").Shared.config.Rifts)
local Props = require(script.Parent.Props)

local Rifts = {}

local rgb = Color3.fromRGB
local STEP = 12 -- studs between two kinks
-- above the floor plates, below the road (0.075)
local Y = 0.05
local WALL = rgb(9, 8, 17)
local RIM = 0.45 -- studs of dark edge, also where a crack is thin
local THIN = Data.THIN
local VIOLET = { deep = rgb(50, 16, 98), glow = rgb(190, 120, 255) } -- never red: red on the ground is danger
local CYAN = { deep = rgb(8, 52, 104), glow = rgb(104, 226, 255) }
local LIGHT = { violet = VIOLET, cyan = CYAN }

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
	for _, rift in Data.AbyssGate do
		local list, widths = tear(rift, ctx.rng)
		local light = LIGHT[rift[1]]
		-- dark at the lips and white hot in the middle: molten light deep down, not a painted ribbon
		strip(host, list, widths, -0.5, -0.16, -RIM, light.deep)
		strip(host, list, widths, -0.16, 0.16, 0, light.glow, { LightEmission = 0.6 })
		strip(host, list, widths, 0.16, 0.5, RIM, light.deep)
	end
end

return Rifts
