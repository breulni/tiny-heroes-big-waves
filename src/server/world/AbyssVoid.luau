-- Everything around the platform of The Abyss Gate: two colliding maelstroms and stars far below, the great ring
-- with its living surface, and the broken pieces of the world that hang on chains.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)

local Void = {}

local rgb = Color3.fromRGB
local block = Props.block
local origin = CFrame.identity
local VORTEX = "rbxasset://textures/particles/forcefield_vortex_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local CYAN, CRIMSON = rgb(40, 200, 255), rgb(255, 30, 72)
local ROCK, ROCK_DARK = rgb(52, 55, 72), rgb(38, 40, 56)
local IRON = rgb(74, 76, 92)
-- where the ring stands; the opening of prop/RiftGate at scale 1
Void.GATE = { x = 0, z = -100, y = -6, scale = 2.5 }
local HOLE = { y = 17, diameter = 21 }

local function sheet(parent, cf, size, face, color, transparency)
	local disc = Props.part(parent, size, cf, color)
	disc.Transparency = 1
	disc.CastShadow = false
	local decal = Instance.new("Decal")
	decal.Face = face
	decal.Texture = VORTEX
	decal.Color3 = color
	decal.Transparency = transparency
	decal.Parent = disc
	return disc
end

-- The sky below: a dark sheet, a crimson and a cyan maelstrom that turn against each other, and stars.
function Void.below(parent)
	local floor = block(parent, origin, 0, -130, -30, 1150, 1, 1150, rgb(8, 12, 30), Enum.Material.Neon)
	floor.CastShadow = false
	for _, storm in { { -170, -20, CRIMSON, 0.05 }, { 170, -30, CYAN, -0.05 } } do
		local swirl = Props.motion(parent, "spin", storm[4], 0)
		local at = CFrame.new(storm[1], -78, storm[2])
		swirl.PrimaryPart =
			sheet(swirl, at, Vector3.new(460, 0.2, 460), Enum.NormalId.Top, storm[3], 0.05)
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

-- The ring at the end of the world. Two sheets of light turn against each other in its opening, light is sucked in,
-- and a carpet of it falls over the steps.
function Void.gate(parent)
	local gate = Void.GATE
	local base = Props.at(gate.x, gate.z, 180, gate.y)
	Props.mesh(parent, "RiftGate", base, gate.scale, false)
	local centre = base * CFrame.new(0, HOLE.y * gate.scale, 0)
	local width = HOLE.diameter * gate.scale

	local pool = Props.part(
		parent,
		Vector3.new(0.6, width, width),
		centre * CFrame.Angles(0, math.rad(90), 0),
		rgb(6, 58, 92),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	pool.CastShadow = false
	for _, layer in { { 0.8, 1.25, CYAN, 0.5 }, { 1.4, 0.8, rgb(190, 250, 255), -0.9 } } do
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
	-- the landing of the ring
	{ 0, -98, 104, 34, 0, 0.6, 0 },
	{ -78, -92, 44, 24, 8, 3, -2 },
	{ 80, -93, 48, 26, -7, 2.4, 2 },
	{ -124, -92, 36, 22, -14, 6, 4 },
	{ 126, -90, 34, 24, 12, 7, -4 },
	{ -142, -56, 22, 30, 4, 0.4, 0 },
	{ -143, 58, 24, 32, -5, 0.4, 0 },
	{ 143, 56, 24, 32, 5, 0.4, 0 },
	{ 142, -58, 22, 30, -4, 0.4, 0 },
	{ -146, 4, 20, 42, 9, 3, -3 },
	{ 146, -2, 20, 44, 7, 3, 3 },
	{ -96, 90, 56, 22, 5, 2.4, 0 },
	{ -30, 92, 50, 26, -4, 3, 2 },
	{ 34, 90, 52, 22, 6, 2.6, -2 },
	{ 98, 91, 54, 24, -5, 2.4, 0 },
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
			ROCK:Lerp(ROCK_DARK, i % 3 / 2),
			Enum.Material.Basalt
		)
		slab.CastShadow = false
	end
end

-- Pieces that came loose and drift. { x, y, z, yaw, scale }
local DRIFT = {
	{ -168, -8, -44, 20, 3.2 },
	{ 170, -4, -52, 200, 3.6 },
	{ -172, -14, 40, 80, 2.8 },
	{ 174, -10, 34, 140, 3 },
	{ -64, 34, -150, 60, 4 },
	{ 70, 44, -158, 250, 4.4 },
	{ -110, 62, -180, 10, 5 },
	{ 122, 20, -140, 120, 3.4 },
}

function Void.drift(parent)
	for i, item in DRIFT do
		if i % 2 == 0 or Props.has == nil then
			local piece = Props.motion(parent, "bob", 0.35 + i % 3 * 0.12, 1.6 + i % 3 * 0.7)
			local cf = CFrame.new(item[1], item[2], item[3]) * CFrame.Angles(0.2, math.rad(item[4]), 0.15)
			if not Props.mesh(piece, "VoidRocks", cf, item[5], false) then
				Props.rock(piece, cf, ROCK, item[5] * 2, Enum.Material.Basalt)
			end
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
		local cf = CFrame.new(from:Lerp(to, t) + sag) * along.Rotation * CFrame.Angles(0, 0, math.rad(i % 2 * 90))
		local link = Props.part(
			parent,
			Vector3.new(size, size * 0.34, length / links * 1.18),
			cf,
			IRON,
			Enum.Material.DiamondPlate
		)
		link.CastShadow = false
	end
end

return Void
