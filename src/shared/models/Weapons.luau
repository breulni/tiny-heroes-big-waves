-- Weapons built from parts: Weapons.build(shape, finish) -> Model. The hand holds it at the origin, a blade points to
-- +Y and its flat side looks along Z. Looks only: every weapon of a class hits exactly the same.
local Finishes = require(script.Parent.Parent.config.Finishes)
local Smith = require(script.Parent.Smith)

local Weapons = {}

local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
local METAL, NEON, WOOD, LEATHER =
	Enum.Material.Metal, Enum.Material.Neon, Enum.Material.WoodPlanks, Enum.Material.Leather
local TEXTURES = "rbxasset://textures/particles/"

local function handle(self, long, pommel)
	local f = self.f
	self:rod(0, 0.55 - long / 2, long, 0.24, f.grip, LEATHER)
	self:ball(0, 0.5 - long, pommel or 0.42, f.edge, NEON)
end

local shapes = {}

function shapes.longsword(s, f)
	handle(s, 1.3)
	s:box(0, 0.68, 1.7, 0.26, 0.34, f.metal, METAL)
	s:ball(0, 0.68, 0.46, f.edge, NEON)
	s:box(0, 2.6, 0.62, 3.7, 0.16, f.metal, METAL)
	s:box(0, 2.5, 0.16, 3.3, 0.2, f.edge, NEON)
	s:point(4.45, 0.62, 0.8, 0.16, f.metal, METAL)
end

function shapes.greatsword(s, f)
	handle(s, 1.7, 0.5)
	s:box(0, 0.75, 2.1, 0.34, 0.44, f.grip, METAL)
	s:fin(1.05, 0.58, 0.45, 0.7, 0.4, f.edge, NEON)
	s:fin(-1.05, 0.58, -0.45, 0.7, 0.4, f.edge, NEON)
	s:box(-0.06, 2.75, 1.16, 3.7, 0.24, f.metal, METAL)
	s:box(0.58, 2.75, 0.14, 3.7, 0.16, f.edge, NEON)
	s:fin(-0.64, 4.6, 1.29, 1.25, 0.24, f.metal, METAL)
	s:box(-0.2, 1.7, 0.3, 0.9, 0.3, f.grip, METAL, 0)
end

-- One long curved edge.
function shapes.crescent(s, f)
	handle(s, 1.5, 0.34)
	s:rod(0, 0.66, 0.16, 0.95, f.edge, NEON)
	local back, edge = {}, {}
	for i = 0, 6 do
		local t = i / 6
		local bow = 1.5 * t * t - 0.5 * math.sin(t * math.pi)
		back[i + 1] = { -bow, 0.75 + t * 4.4 }
		edge[i + 1] = { -bow + 0.24, 0.8 + t * 4.3 }
	end
	s:line(back, 0.44, 0.24, 0.17, f.metal, METAL)
	s:line(edge, 0.12, 0.07, 0.12, f.edge, NEON)
end

-- A blade that waves like a flame.
function shapes.flame(s, f)
	handle(s, 1.4)
	s:fin(0.1, 0.55, 0.95, 0.7, 0.3, f.metal, METAL)
	s:fin(-0.1, 0.55, -0.95, 0.7, 0.3, f.metal, METAL)
	local wave, core = {}, {}
	for i = 0, 8 do
		local x = math.sin(i * 1.55) * 0.22 * (1 - i / 11)
		wave[i + 1] = { x, 0.8 + i * 0.47 }
		core[i + 1] = { x, 0.8 + i * 0.45 }
	end
	s:line(wave, 0.8, 0.3, 0.15, f.metal, METAL)
	s:line(core, 0.3, 0.12, 0.2, f.edge, NEON)
end

function shapes.crystal(s, f)
	handle(s, 1.3)
	s:ball(0, 0.8, 0.8, f.metal, METAL)
	local glass = Enum.Material.Glass
	for _, shard in
		{
			{ 0, 0, 0.8, 4.3 },
			{ 0.2, -14, 0.5, 2.6 },
			{ -0.2, 14, 0.5, 2.9 },
			{ 0.3, -34, 0.36, 1.4 },
			{ -0.3, 34, 0.36, 1.5 },
		}
	do
		local base = CF(shard[1], 0.8, 0) * ANG(0, 0, rad(shard[2]))
		s:point(0.5, shard[3], shard[4], 0.34, f.metal, glass, base)
		s:point(0.3, shard[3] * 0.4, shard[4] * 0.9, 0.38, f.edge, NEON, base)
	end
end

-- Teeth along both sides.
function shapes.saw(s, f)
	handle(s, 1.5)
	s:box(0, 0.72, 1.5, 0.3, 0.4, f.grip, METAL)
	s:box(0, 2.7, 0.6, 3.8, 0.2, f.metal, METAL)
	s:box(0, 2.6, 0.18, 3.5, 0.24, f.edge, NEON)
	for i = 0, 4 do
		s:fin(0.28, 1.15 + i * 0.68, 0.42, 0.6, 0.16, f.metal, METAL)
		s:fin(-0.28, 1.15 + i * 0.68, -0.42, 0.6, 0.16, f.metal, METAL)
	end
	s:point(4.6, 0.6, 0.75, 0.2, f.metal, METAL)
end

local function axeHead(s, f, side, y, size)
	for i = -2, 2 do
		local angle = rad(i * 24)
		local x, dy = math.cos(angle), math.sin(angle)
		local turn = i * 24 * side
		s:box(side * x * size * 0.62, y + dy * size * 0.8, size * 0.85, size * 0.5, 0.2, f.metal, METAL, turn)
		s:box(
			side * x * size * 1.08,
			y + dy * size * 1.05,
			size * 0.12,
			size * 0.52,
			0.14,
			f.edge,
			NEON,
			turn
		)
	end
end

function shapes.axe(s, f)
	s:rod(0, 1.7, 5, 0.26, f.grip, WOOD)
	s:ball(0, -0.85, 0.42, f.edge, NEON)
	axeHead(s, f, 1, 3.5, 1.35)
	s:fin(-0.1, 3.2, -0.9, 0.7, 0.22, f.metal, METAL)
	s:point(4.1, 0.4, 0.8, 0.22, f.metal, METAL)
end

function shapes.twinaxe(s, f)
	s:rod(0, 1.7, 5.2, 0.28, f.grip, WOOD)
	s:ball(0, -0.95, 0.46, f.edge, NEON)
	axeHead(s, f, 1, 3.5, 1.3)
	axeHead(s, f, -1, 3.5, 1.3)
	s:ball(0, 3.5, 0.66, f.edge, NEON)
end

function shapes.hammer(s, f)
	s:rod(0, 1.5, 4.8, 0.3, f.grip, WOOD)
	s:ball(0, -0.95, 0.5, f.metal, METAL)
	s:box(0, 3.7, 2.5, 1.35, 1.35, f.metal, METAL)
	s:box(1.3, 3.7, 0.22, 1.1, 1.1, f.edge, NEON)
	s:box(-1.3, 3.7, 0.22, 1.1, 1.1, f.edge, NEON)
	s:box(0, 3.7, 0.5, 1.55, 1.55, f.grip, METAL)
	s:point(4.45, 0.7, 0.6, 0.5, f.metal, METAL)
end

function shapes.mace(s, f)
	s:rod(0, 1.3, 4.2, 0.28, f.grip, WOOD)
	s:ball(0, -0.85, 0.4, f.edge, NEON)
	s:ball(0, 3.7, 1.5, f.metal, METAL)
	s:rod(0, 3.7, 0.2, 1.56, f.edge, NEON)
	for i = 0, 6 do
		s:point(0.68, 0.42, 0.75, 0.3, f.metal, METAL, CF(0, 3.7, 0) * ANG(0, 0, rad(i * 40 - 120)))
	end
end

-- Staffs: the hand holds them at 0, the head is on top.
local function pole(s, f, material)
	s:rod(0, 0.5, 5.4, 0.22, f.grip, material or WOOD)
	s:ball(0, -2.2, 0.34, f.metal, METAL)
	s:box(0, 2.9, 0.42, 0.3, 0.42, f.metal, METAL)
end

function shapes.orb(s, f)
	pole(s, f)
	s:ball(0, 3.85, 1.05, f.edge, NEON)
	for _, side in { 1, -1 } do
		s:line(
			{ { 0.1 * side, 2.95 }, { 0.62 * side, 3.4 }, { 0.72 * side, 4 }, { 0.42 * side, 4.6 } },
			0.24,
			0.1,
			0.24,
			f.metal,
			METAL
		)
	end
end

function shapes.brazier(s, f)
	pole(s, f)
	s:fin(0.1, 3, 0.8, 0.9, 0.7, f.metal, METAL)
	s:fin(-0.1, 3, -0.8, 0.9, 0.7, f.metal, METAL)
	s:box(0, 3.5, 0.5, 0.9, 0.7, f.metal, METAL)
	for _, flame in { { 0, 0, 1.7 }, { 0.3, -14, 1.2 }, { -0.3, 14, 1.1 } } do
		s:point(0, 0.5, flame[3], 0.4, f.edge, NEON, CF(flame[1], 3.85, 0) * ANG(0, 0, rad(flame[2])))
	end
end

function shapes.moon(s, f)
	pole(s, f)
	local outer = {}
	for i = 0, 8 do
		local angle = rad(-60 + i * 37)
		outer[i + 1] = { math.sin(angle) * 0.95, 4.05 - math.cos(angle) * 0.95 }
	end
	s:line(outer, 0.42, 0.12, 0.2, f.metal, METAL)
	s:ball(0.05, 4.05, 0.6, f.edge, NEON)
end

function shapes.prism(s, f)
	pole(s, f, METAL)
	local glass = Enum.Material.Glass
	for _, shard in { { 0, 0, 0.7, 2 }, { 0.5, -26, 0.4, 1.2 }, { -0.5, 26, 0.4, 1.2 } } do
		local base = CF(shard[1], 3.3, 0) * ANG(0, 0, rad(shard[2]))
		s:point(0.3, shard[3], shard[4], 0.4, f.metal, glass, base)
		s:point(-0.3, shard[3], 0.5, 0.4, f.metal, glass, base * ANG(rad(180), 0, 0))
		s:point(0.3, shard[3] * 0.4, shard[4] * 0.85, 0.44, f.edge, NEON, base)
	end
end

function shapes.trident(s, f)
	pole(s, f, METAL)
	s:box(0, 3.2, 1.5, 0.22, 0.26, f.metal, METAL)
	for _, prong in { { 0, 1.7 }, { 0.68, 1.2 }, { -0.68, 1.2 } } do
		s:point(3.3, 0.34, prong[2], 0.2, f.edge, NEON, CF(prong[1], 0, 0))
	end
end

-- Bows: limbs from the grip up, mirrored down. +X is away from the archer, the string hangs at the tips.
local function limbs(s, f, points, from, to, material)
	local below = {}
	for i, point in points do
		below[i] = { point[1], -point[2] }
	end
	s:line(points, from, to, 0.2, f.metal, material or METAL)
	s:line(below, from, to, 0.2, f.metal, material or METAL)
	s:box(0, 0, 0.34, 0.8, 0.3, f.grip, LEATHER)
	local tip = points[#points]
	s:box(tip[1], 0, 0.05, tip[2] * 2, 0.05, f.edge, NEON)
	return tip
end

function shapes.longbow(s, f)
	limbs(s, f, { { 0.05, 0.3 }, { 0, 1 }, { -0.25, 1.65 }, { -0.7, 2.2 } }, 0.26, 0.14, WOOD)
	s:ball(-0.02, 0.62, 0.3, f.edge, NEON)
	s:ball(-0.02, -0.62, 0.3, f.edge, NEON)
end

function shapes.recurve(s, f)
	limbs(
		s,
		f,
		{ { 0.1, 0.3 }, { 0.22, 0.85 }, { 0, 1.4 }, { -0.5, 1.8 }, { -0.75, 2.05 }, { -0.7, 2.4 } },
		0.34,
		0.16
	)
	for _, side in { 1, -1 } do
		s:box(0.24, side * 0.85, 0.14, 0.6, 0.26, f.edge, NEON, side * 8)
	end
end

function shapes.winged(s, f)
	limbs(s, f, { { 0.05, 0.3 }, { 0.05, 1 }, { -0.3, 1.7 }, { -0.75, 2.2 } }, 0.3, 0.16)
	for i = 0, 3 do
		for _, side in { 1, -1 } do
			local base = CF(0.05 - i * 0.12, side * (0.55 + i * 0.42), 0)
				* ANG(0, 0, rad(side * (-62 + i * 12)))
			s:point(
				0,
				0.34,
				1.15 - i * 0.12,
				0.1,
				if i % 2 == 0 then f.edge else f.metal,
				if i % 2 == 0 then NEON else METAL,
				base
			)
		end
	end
end

function shapes.thorn(s, f)
	limbs(
		s,
		f,
		{ { 0, 0.3 }, { 0.16, 0.8 }, { -0.05, 1.3 }, { -0.2, 1.75 }, { -0.7, 2.25 } },
		0.32,
		0.14,
		WOOD
	)
	for i = 0, 3 do
		for _, side in { 1, -1 } do
			local base = CF(0.12 - i * 0.14, side * (0.5 + i * 0.45), 0) * ANG(0, 0, rad(side * -70))
			s:point(0, 0.22, 0.55, 0.14, f.edge, NEON, base)
		end
	end
end

function shapes.shard(s, f)
	limbs(s, f, { { 0.05, 0.3 }, { 0, 1 }, { -0.3, 1.6 }, { -0.7, 2.15 } }, 0.3, 0.14)
	for i, shard in { { 0.5, -40, 1.1 }, { 1.05, -12, 1.5 }, { 1.5, 14, 1.25 } } do
		for _, side in { 1, -1 } do
			local base = CF(0.05 - i * 0.1, side * shard[1], 0)
				* ANG(0, 0, rad(if side > 0 then shard[2] else 180 - shard[2]))
			s:point(0, 0.42, shard[3], 0.24, f.metal, Enum.Material.Glass, base)
			s:point(0, 0.16, shard[3] * 0.85, 0.27, f.edge, NEON, base)
		end
	end
end

function shapes.horn(s, f)
	limbs(s, f, { { 0.1, 0.3 }, { 0.3, 0.9 }, { 0.15, 1.5 }, { -0.35, 2 }, { -0.95, 2.2 } }, 0.5, 0.16)
	for _, side in { 1, -1 } do
		s:box(0.24, side * 0.7, 0.58, 0.14, 0.28, f.edge, NEON, side * 14)
		s:box(0.26, side * 1.15, 0.52, 0.12, 0.28, f.edge, NEON, side * -6)
	end
end

-- A heavy bow with a blade on each limb.
function shapes.warbow(s, f)
	limbs(s, f, { { 0.05, 0.3 }, { 0.1, 1.05 }, { -0.3, 1.8 }, { -0.8, 2.35 } }, 0.42, 0.2)
	for _, side in { 1, -1 } do
		local base = CF(0.16, side * 0.5, 0) * (if side > 0 then CFrame.identity else ANG(rad(180), 0, 0))
		s:fin(0, 0, 0.6, 1.5, 0.12, f.metal, METAL, base)
		s:box(0.12, side * 1.05, 0.1, 1.2, 0.3, f.edge, NEON, side * 4)
	end
end

local FX = {
	fire = { TEXTURES .. "fire_main.dds", 0.75, 9, 1, 1.6 },
	sparkle = { TEXTURES .. "sparkles_main.dds", 0.3, 9, 1, 1 },
	smoke = { TEXTURES .. "smoke_main.dds", 0.8, 6, 0.4, 0.8 },
}

function Weapons.has(shape: string): boolean
	return shapes[shape] ~= nil
end

function Weapons.build(shape: string, finishId: string): Model
	local f = Finishes[finishId]
	local smith = Smith.new(f, "Weapon")
	local model = smith.model
	shapes[shape](smith, f)
	local fx = FX[f.fx]
	if fx then
		-- on the longest piece, which is the blade or the string
		local host: BasePart?
		for _, part in model:GetChildren() do
			if not host or part.Size.Y > host.Size.Y then
				host = part
			end
		end
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = fx[1]
		emitter.Color = ColorSequence.new(f.edge)
		emitter.Size = NumberSequence.new(fx[2], 0)
		emitter.Transparency = NumberSequence.new(0.35, 1)
		emitter.Rate = fx[3]
		emitter.LightEmission = fx[4]
		emitter.Speed = NumberRange.new(fx[5] * 0.5, fx[5])
		emitter.Lifetime = NumberRange.new(0.4, 0.8)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = host
	end
	return model
end

return Weapons
