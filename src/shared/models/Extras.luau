-- What an armor look adds to the hero: horns, a cape, wings. Each one is built for a body part of ordinary size and
-- scaled to the real one. Extras.list[name] = { part names (R15, R6), size of that part, build(smith, finish, side) }
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
local METAL, NEON, CLOTH, LEATHER =
	Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Fabric, Enum.Material.Leather

local Extras = {}

local HEAD, TORSO = { { "Head" } }, { { "UpperTorso", "Torso" } }
local ARMS = { { "LeftUpperArm", "Left Arm" }, { "RightUpperArm", "Right Arm" } }
local TO_BACK = ANG(0, rad(-90), 0) -- +X of a drawing becomes the back of the hero

-- Moves everything made after `from` parts, for drawings that do not lie in the front plane.
local function move(s, from: number, cf: CFrame)
	for i, part in s.model:GetChildren() do
		if i > from then
			part.CFrame = cf * part.CFrame
		end
	end
end

local function horns(s, f)
	for _, side in { 1, -1 } do
		s:line({
			{ 0.75 * side, 0.45 },
			{ 1.15 * side, 0.6 },
			{ 1.42 * side, 0.95 },
			{ 1.45 * side, 1.4 },
			{ 1.25 * side, 1.8 },
		}, 0.4, 0.14, 0.3, f.grip, METAL)
		s:box(1.05 * side, 0.56, 0.12, 0.46, 0.44, f.edge, NEON, -70 * side)
		s:box(1.24 * side, 1.84, 0.1, 0.3, 0.14, f.edge, NEON, 28 * side)
	end
end

local function crown(s, f)
	for i = 1, 10 do
		local from = #s.model:GetChildren()
		s:box(0, 0, 0.62, 0.3, 0.12, f.edge, METAL)
		s:point(0.12, 0.42, if i % 2 == 0 then 0.75 else 0.45, 0.12, f.edge, METAL)
		s:ball(0, 0.02, 0.16, f.grip, NEON)
		move(s, from, ANG(0, rad(i * 36), 0) * CF(0, 0.95, -0.9))
	end
end

local function plume(s, f)
	local top = { { -0.7, 0.95 }, { -0.2, 1.4 }, { 0.45, 1.5 }, { 1.05, 1.15 }, { 1.4, 0.5 }, { 1.5, -0.1 } }
	s:line(top, 0.62, 0.3, 0.22, f.metal, CLOTH)
	local edge = {}
	for i, point in top do
		edge[i] = { point[1] * 1.12, point[2] + 0.2 }
	end
	s:line(edge, 0.26, 0.12, 0.14, f.edge, NEON)
	move(s, 0, TO_BACK)
end

local function halo(s, f)
	for i = 1, 14 do
		local from = #s.model:GetChildren()
		s:box(0, 0, 0.46, 0.12, 0.12, f.edge, NEON)
		move(s, from, CF(0, 1.75, 0.2) * ANG(rad(-14), 0, 0) * ANG(0, rad(i * 360 / 14), 0) * CF(0, 0, -0.95))
	end
end

local function cape(s, f)
	s:box(0, 0.86, 2.1, 0.24, 0.5, f.edge, METAL)
	s:box(0, -0.55, 1.9, 2.7, 0.08, f.metal, CLOTH)
	s:box(0, -1.85, 1.9, 0.16, 0.1, f.edge, NEON)
	for _, side in { 1, -1 } do
		s:box(0.55 * side, -0.55, 0.12, 2.6, 0.14, f.grip, CLOTH)
	end
	move(s, 0, CF(0, 0, 0.68) * ANG(rad(-13), 0, 0))
end

local function wings(s, f)
	for _, side in { 1, -1 } do
		for i = 0, 5 do
			local base = CF(side * 0.25, 0.5 - i * 0.1, 0) * ANG(0, 0, rad(-side * (28 + i * 19)))
			local long = 3 - i * 0.32
			s:point(
				0.3,
				0.56,
				long,
				0.08,
				if i % 2 == 0 then f.metal else f.edge,
				if i % 2 == 0 then METAL else NEON,
				base
			)
		end
		s:box(side * 0.5, 0.75, 0.3, 1.1, 0.24, f.grip, METAL, -side * 48)
	end
	move(s, 0, CF(0, 0, 0.72))
end

local function spikes(s, f, side)
	for i, spike in { { -20, 0.9 }, { -48, 1.25 }, { -80, 0.95 } } do
		local base = CF(side * 0.35, 0.55 - i * 0.12, 0) * ANG(0, 0, rad(side * spike[1]))
		s:point(0.25, 0.4, spike[2], 0.32, f.metal, METAL, base)
		s:point(0.55, 0.16, spike[2] * 0.85, 0.36, f.edge, NEON, base)
	end
end

-- A tall shield on the outside of the left arm.
local function shield(s, f)
	s:box(0, 0.25, 1.9, 1.7, 0.2, f.metal, METAL)
	s:point(0, 1.9, 1.1, 0.2, f.metal, METAL, CF(0, -0.6, 0) * ANG(rad(180), 0, 0))
	s:box(0, 0.05, 0.24, 2, 0.28, f.edge, NEON)
	s:box(0, 0.4, 1.3, 0.24, 0.28, f.edge, NEON)
	for _, side in { 1, -1 } do
		s:box(0.95 * side, 0.25, 0.16, 1.8, 0.28, f.grip, METAL)
	end
	s:box(0, 1.12, 2, 0.16, 0.28, f.grip, METAL)
	move(s, 0, CF(-0.72, -0.55, -0.15) * ANG(0, rad(90), 0))
end

-- A tall hat that bends backwards, out of smaller and smaller rings.
local function hat(s, f)
	s:rod(0, 0.52, 0.12, 2.9, f.metal, CLOTH)
	s:rod(0, 0.7, 0.34, 1.62, f.edge, NEON)
	local y, z, lean = 0.95, 0, 0
	for i = 1, 7 do
		local from = #s.model:GetChildren()
		s:rod(0, 0, 0.42, 1.55 - i * 0.2, f.metal, CLOTH)
		move(s, from, CF(0, y, z) * ANG(rad(lean), 0, 0))
		lean += 9
		y += 0.36 * math.cos(rad(lean))
		z += 0.36 * math.sin(rad(lean))
	end
	s:ball(0, 0, 0.3, f.edge, NEON)
	move(s, #s.model:GetChildren() - 1, CF(0, y - 0.05, z + 0.1))
end

-- A wide collar and a cape for the chest; the skirt is for the hips.
local function robe(s, f)
	for i = -3, 3 do
		local from = #s.model:GetChildren()
		s:box(0, 0.35, 0.62, 0.9, 0.1, f.metal, CLOTH)
		s:box(0, 0.82, 0.62, 0.1, 0.13, f.edge, NEON)
		move(s, from, CF(0, 0.8, 0.1) * ANG(0, rad(i * 32), 0) * CF(0, 0, 0.85) * ANG(rad(16), 0, 0))
	end
	s:box(0, 0, 2.1, 1.72, 1.12, f.metal, CLOTH)
	s:box(0, 0, 0.22, 1.74, 1.16, f.edge, NEON)
	s:box(0, -0.72, 2.16, 0.26, 1.18, f.grip, LEATHER)
end

Extras.list = {
	horns = { HEAD, 1.2, horns },
	crown = { HEAD, 1.2, crown },
	plume = { HEAD, 1.2, plume },
	halo = { HEAD, 1.2, halo },
	cape = { TORSO, 2, cape },
	wings = { TORSO, 2, wings },
	spikes = { ARMS, 1, spikes },
	shield = { { { "LeftLowerArm", "Left Arm" } }, 1, shield },
	hat = { HEAD, 1.2, hat },
	robe = { TORSO, 2, robe },
}

return Extras
