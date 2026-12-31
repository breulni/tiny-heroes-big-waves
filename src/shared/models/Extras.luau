-- What an armor look adds to the hero: horns, a cape, wings. Each one is built for a body part of ordinary size and
-- scaled to the real one. Extras.list[name] = { part names (R15, R6), size of that part, build(smith, finish, side) }
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
local METAL, NEON, CLOTH = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Fabric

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

Extras.list = {
	horns = { HEAD, 1.2, horns },
	crown = { HEAD, 1.2, crown },
	plume = { HEAD, 1.2, plume },
	halo = { HEAD, 1.2, halo },
	cape = { TORSO, 2, cape },
	wings = { TORSO, 2, wings },
	spikes = { ARMS, 1, spikes },
}

return Extras
