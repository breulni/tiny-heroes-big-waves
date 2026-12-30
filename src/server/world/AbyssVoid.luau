-- Everything around the platform of The Abyss Gate: two colliding maelstroms and stars far below, the great ring
-- with its living surface, and the broken pieces of the world that hang on chains.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)

local Void = {}

local rgb = Color3.fromRGB
local block = Props.block
local origin = CFrame.identity
local VORTEX = "rbxasset://textures/particles/forcefield_vortex_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local CYAN, CRIMSON = rgb(40, 200, 255), rgb(255, 30, 72)
local ROCK_WEST, ROCK_EAST = rgb(78, 56, 70), rgb(52, 68, 88)
local IRON = rgb(74, 76, 92)
-- where the ring stands; the opening of prop/RiftGate at scale 1
Void.GATE = { x = 0, z = -104, y = -10, scale = 3.2 }
local HOLE = { y = 8, diameter = 20 }

local function picture(disc, face, texture, color, transparency)
	local decal = Instance.new("Decal")
	decal.Face = face
	decal.Texture = texture
	decal.Color3 = color
	decal.Transparency = transparency
	decal.Parent = disc
end

local function sheet(parent, cf, size, face, color, transparency)
	local disc = Props.part(parent, size, cf, color)
	disc.Transparency = 1
	disc.CastShadow = false
	picture(disc, face, VORTEX, color, transparency)
	return disc
end

-- The sky below: a dark sheet, a crimson and a cyan maelstrom that turn against each other, and stars.
function Void.below(parent)
	local floor = block(parent, origin, 0, -130, -30, 1150, 1, 1150, rgb(10, 15, 42), Enum.Material.Neon)
	floor.CastShadow = false
	for _, storm in { { -170, -20, CRIMSON, 0.05 }, { 170, -30, CYAN, -0.05 } } do
		local swirl = Props.motion(parent, "spin", storm[4], 0)
		local at = CFrame.new(storm[1], -78, storm[2])
		local disc = sheet(swirl, at, Vector3.new(460, 0.2, 460), Enum.NormalId.Top, storm[3], 0)
		picture(disc, Enum.NormalId.Top, SMOKE, storm[3], 0.35)
		swirl.PrimaryPart = disc
	end
	local stars = Props.part(parent, Vector3.new(640, 30, 520), CFrame.new(0, -60, -30), CYAN)
	stars.Name = "Stars"
	stars.Transparency = 1
	stars.CastShadow = false
	Props.emitter(stars, {
		Texture = SPARK,
		Color = ColorSequence.new(rgb(230, 240, 255)),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 2.6),
			NumberSequenceKeypoint.new(0.8, 2.6),
			NumberSequenceKeypoint.new(1, 0),
		}),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(10, 16),
		Rate = 9,
		Speed = NumberRange.new(0.4, 1.2),
	})
end

-- A crimson galaxy in the sky right behind the ring.
function Void.above(parent)
	local swirl = Props.motion(parent, "spin", 0.03, 0, Vector3.zAxis)
	local at = CFrame.lookAt(Vector3.new(0, 96, -400), Vector3.new(0, 20, 60))
	local disc = sheet(swirl, at, Vector3.new(520, 520, 0.2), Enum.NormalId.Front, CRIMSON, 0)
	picture(disc, Enum.NormalId.Front, SMOKE, rgb(190, 20, 90), 0.5)
	swirl.PrimaryPart = disc
end

-- The ring in rough blocks, for as long as the library has no mesh of it.
local function ring(parent, centre, width)
	for i = 0, 8 do
		local turn = centre * CFrame.Angles(0, 0, math.rad(-20 + i * 27.5))
		local size = Vector3.new(11 + i % 2 * 4, width * 0.29, 12 + i % 2 * 3)
		local color = ROCK_EAST:Lerp(rgb(24, 26, 40), 0.35 + i % 2 * 0.2)
		Props.part(parent, size, turn * CFrame.new(width / 2 + 4, 0, 0), color, Enum.Material.Basalt).CastShadow =
			false
		if i % 2 == 0 then
			local rune = turn * CFrame.new(width / 2 + 3, 0, -6.2)
			Props.part(parent, Vector3.new(1.4, width * 0.12, 0.6), rune, CYAN, Enum.Material.Neon).CastShadow =
				false
		end
	end
end

-- The ring at the end of the world, sunk halfway into its landing. Two sheets of light turn against each other in its opening, light is sucked in,
-- and a halo turns behind it.
function Void.gate(parent)
	local gate = Void.GATE
	local base = Props.at(gate.x, gate.z, 180, gate.y)
	local built = Props.mesh(parent, "RiftGate", base, gate.scale, false)
	local centre = base * CFrame.new(0, HOLE.y * gate.scale, 0)
	local width = HOLE.diameter * gate.scale
	if not built then
		ring(parent, centre, width)
	end

	local pool = Props.part(
		parent,
		Vector3.new(0.6, width, width),
		centre * CFrame.Angles(0, math.rad(90), 0),
		rgb(6, 58, 92),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	pool.CastShadow = false
	for _, layer in { { 1, 1, CYAN, 0.5 }, { 2, 0.7, rgb(190, 250, 255), -0.9 }, { -14, 2, CYAN, 0.12 } } do
		local swirl = Props.motion(parent, "spin", layer[4], 0, Vector3.zAxis)
		local size = Vector3.new(width * layer[2], width * layer[2], 0.1)
		swirl.PrimaryPart =
			sheet(swirl, centre * CFrame.new(0, 0, -layer[1]), size, Enum.NormalId.Front, layer[3], 0)
	end

	local mouth = Dressing.hub(parent, centre * CFrame.new(0, 0, -6), Vector3.new(width, width, 2))
	Props.glow(mouth, CYAN, 60, 3)
	Props.emitter(mouth, {
		Texture = SPARK,
		Color = ColorSequence.new(rgb(200, 250, 255), CYAN),
		Size = NumberSequence.new(2.4, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(1.6, 2.6),
		Rate = 14,
		Speed = NumberRange.new(5, 12),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Front,
	})
end

-- Broken ground around the platform, with the light of the void in between. Nobody can walk there.
-- { x, z, width, depth, yaw, how far it sank, tilt }
local ISLANDS = {
	-- the landing of the ring, level with the platform
	{ 0, -98, 136, 42, 0, 0.02, 0 },
	{ -88, -91, 38, 25, 7, 2.4, -2 },
	{ 92, -92, 42, 27, -6, 2, 2 },
	{ -124, -90, 34, 20, -12, 5, 4 },
	{ 128, -89, 32, 22, 11, 6, -4 },
	{ -146, -58, 28, 38, 4, 0.4, 0 },
	{ -140, -24, 16, 15, -8, 1.6, 0 },
	{ -144, 14, 24, 44, 6, 2.2, -3 },
	{ -147, 60, 30, 34, -5, 0.4, 0 },
	{ 147, 58, 30, 36, 5, 0.4, 0 },
	{ 140, 25, 16, 15, 8, 1.6, 0 },
	{ 144, -14, 24, 44, -6, 2.2, 3 },
	{ 146, -60, 28, 36, -4, 0.4, 0 },
	-- the cracks of the platform run on between these
	{ -103, 88, 58, 22, 3, 1.4, 0 },
	{ -55, 86, 21, 15, -7, 3, 0 },
	{ -20, 90, 31, 25, 5, 2, 2 },
	{ 25, 87, 40, 19, -4, 1.6, 0 },
	{ 63, 88, 18, 20, 8, 3.4, -3 },
	{ 106, 89, 52, 24, -4, 1.4, 0 },
	-- further out they are already falling
	{ -76, 108, 26, 13, 14, 9, 7 },
	{ 2, 111, 22, 12, -12, 11, -6 },
	{ 78, 109, 24, 14, -9, 8, 6 },
}

function Void.islands(parent)
	for i, item in ISLANDS do
		local height = 10 + i % 3 * 5
		local cf = Props.at(item[1], item[2], item[5], -item[6]) * CFrame.Angles(0, 0, math.rad(item[7]))
		local slab = block(
			parent,
			cf,
			0,
			-height / 2,
			0,
			item[3],
			height,
			item[4],
			(if item[1] < 0 then ROCK_WEST else ROCK_EAST):Lerp(rgb(30, 30, 44), i % 3 / 4),
			Enum.Material.Basalt
		)
		slab.CastShadow = false
	end
end

-- Pieces that came loose and drift. { x, y, z, yaw, scale }
local DRIFT = {
	{ -168, -8, -44, 20, 3.2 },
	{ 170, -4, -52, 200, 3.6 },
	{ -64, 34, -150, 60, 4 },
	{ 70, 44, -158, 250, 4.4 },
	{ -110, 62, -180, 10, 5 },
	{ 122, 20, -140, 120, 3.4 },
}

function Void.drift(parent)
	for i, item in DRIFT do
		local piece = Props.motion(parent, "bob", 0.35 + i % 3 * 0.12, 1.6 + i % 3 * 0.7)
		local cf = CFrame.new(item[1], item[2], item[3]) * CFrame.Angles(0.2, math.rad(item[4]), 0.15)
		if not Props.mesh(piece, "VoidRocks", cf, item[5], false) then
			local rock = if item[1] < 0 then ROCK_WEST else ROCK_EAST
			Props.rock(piece, cf, rock, item[5] * 2, Enum.Material.Basalt)
			local shard = cf
				* CFrame.new(item[5] * 1.6, item[5] * -0.9, item[5])
				* CFrame.Angles(0.7, 0.9, 0.5)
			Props.rock(piece, shard, rock, item[5] * 1.3, Enum.Material.Basalt)
		end
	end
end

-- A chain that holds the platform: links stand and lie in turn.
function Void.chain(parent, from, to, links, size)
	local along = CFrame.lookAt(from, to)
	local length = (to - from).Magnitude
	for i = 1, links do
		local t = (i - 0.5) / links
		local sag = Vector3.new(0, -math.sin(t * math.pi) * length * 0.08, 0)
		local cf = CFrame.new(from:Lerp(to, t) + sag)
			* along.Rotation
			* CFrame.Angles(0, 0, math.rad(i % 2 * 90))
		-- two bars; the ends are hidden in the next link
		for _, x in { -0.32, 0.32 } do
			local bar = cf * CFrame.new(x * size, 0, 0)
			local thick = Vector3.new(size * 0.34, size * 0.34, length / links * 1.2)
			Props.part(parent, thick, bar, IRON, Enum.Material.Metal).CastShadow = false
		end
	end
end

return Void
