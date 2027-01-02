-- Building blocks made of pooled parts: projectiles, lightning, chains, thorns, tentacles, falling rocks, scars.
-- Everything soft (fire, smoke, light, dust) is a particle burst, see Bursts.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)

local Fx = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local Neon = Enum.Material.Neon
local emit = Effects.emit
local UPRIGHT = ANG(0, 0, math.pi / 2)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds"

local function rand(a, b)
	return a + math.random() * (b - a)
end
Fx.rand = rand

function Fx.flat(angle: number): Vector3
	return V3(math.cos(angle), 0, math.sin(angle))
end

function Fx.randomFlat(): Vector3
	return Fx.flat(math.random() * math.pi * 2)
end

local function arcPoint(from, to, height, a)
	return from:Lerp(to, a) + V3(0, height * 4 * a * (1 - a), 0)
end

-- A straight bar of light or metal that thins out.
function Fx.beam(
	from: Vector3,
	to: Vector3,
	thickness: number,
	color: Color3,
	duration: number,
	delay: number?,
	material: any?
)
	local length = (to - from).Magnitude
	if length < 0.05 then
		return
	end
	local cf = CFrame.lookAt((from + to) / 2, to)
	emit(delay or 0, duration, "Block", color, material or Neon, function(p, a)
		local t = thickness * (1 - a * 0.7)
		p.Size = V3(t, t, length)
		p.CFrame = cf
		p.Transparency = a * a
	end)
end

-- Jagged lightning: thin and white hot, drawn twice with a different shape so it flickers.
function Fx.bolt(from: Vector3, to: Vector3, width: number, color: Color3, duration: number, delay: number?)
	local slow = Effects.isSlow()
	local distance = (to - from).Magnitude
	local pieces = if slow then 3 else math.clamp(math.floor(distance / 2.4), 3, 9)
	local reach = math.min(distance * 0.1, 1.5)
	local core = color:Lerp(Color3.new(1, 1, 1), 0.3)
	for strike = 0, if slow then 0 else 1 do
		local previous = from
		local at = (delay or 0) + strike * duration * 0.45
		for i = 1, pieces do
			local point = from:Lerp(to, i / pieces)
			if i < pieces then
				point += V3(rand(-reach, reach), rand(-reach, reach) * 0.6, rand(-reach, reach))
			end
			local thick = width * (if strike == 0 then 0.6 else 0.35)
			Fx.beam(previous, point, thick, core, duration * 0.6, at)
			previous = point
		end
	end
end

function Fx.light(
	position: Vector3,
	color: Color3,
	range: number,
	brightness: number,
	duration: number,
	delay: number?
)
	emit(delay or 0, duration, "Light", color, nil, function(p, a)
		p.CFrame = CF(position)
		local light = p.PointLight
		light.Color = color
		light.Range = range
		light.Brightness = brightness * (1 - a) ^ 1.5
	end)
end

-- Rock (or gold, or ice) thrown out under gravity.
function Fx.debris(
	position: Vector3,
	color: Color3,
	n: number,
	size: number,
	speed: number,
	duration: number,
	delay: number?,
	material: any?
)
	for i = 1, Effects.count(n) do
		local velocity = Fx.randomFlat() * rand(speed * 0.3, speed) + V3(0, rand(speed * 0.8, speed * 1.6), 0)
		local x, y, z = rand(-9, 9), rand(-9, 9), rand(-9, 9)
		local box = V3(rand(0.7, 1.3), rand(0.6, 1), rand(0.7, 1.4)) * size * 0.75
		-- splinters, not building blocks
		local shape = if i % 2 == 0 then "Wedge" else "CornerWedge"
		emit(delay or 0, duration, shape, color, material or Enum.Material.Slate, function(p, a)
			local t = a * duration
			local offset = velocity * t + V3(0, -42 * t * t, 0)
			p.Size = box * (1 - a * a * 0.8)
			p.CFrame = CF(position + V3(offset.X, math.max(offset.Y, 0.3 - position.Y), offset.Z))
				* ANG(x * t, y * t, z * t)
			p.Transparency = 0
		end)
	end
end

-- A lobbed or straight shot with a burning trail. shape "Streak" is round, others are drawn with a streak behind it.
function Fx.shot(
	from: Vector3,
	to: Vector3,
	height: number,
	size: number,
	color: Color3,
	material: any,
	glow: Color3,
	duration: number,
	delay: number?
)
	local spin = rand(6, 11)
	local ready = false
	emit(delay or 0, duration, "Streak", color, material, function(p, a)
		if not ready then
			ready = true
			p.Size = V3(size, size, size)
			p.Top.Position = V3(0, size * 0.42, 0)
			p.Bottom.Position = V3(0, -size * 0.42, 0)
			p.Trail.Color = ColorSequence.new(glow)
			p.Trail.Lifetime = math.min(0.28, duration)
		end
		p.CFrame = CF(arcPoint(from, to, height, a)) * ANG(spin * a, 0, 0)
		p.Transparency = 0
	end)
end

-- A soft picture on the ground that fades: burnt earth, wet stone, a glowing crack.
local plateLayer = 0
function Fx.scar(
	position: Vector3,
	radius: number,
	color: Color3,
	seconds: number,
	delay: number?,
	strength: number?
)
	local solid = 1 - (strength or 0.85)
	local turn = ANG(0, math.random() * 6, 0)
	plateLayer = (plateLayer + 1) % 12
	local height = 0.36 + plateLayer * 0.012 -- so that overlapping scars never flicker
	local time = if Effects.isSlow() then seconds * 0.4 else seconds
	emit(delay or 0, time, "Plate", color, nil, function(p, a)
		p.Size = V3(radius * 2.5, 0.05, radius * 2.5)
		p.CFrame = CF(position.X, position.Y + height, position.Z) * turn
		local decal = p.Decal
		decal.Texture = SMOKE
		decal.Color3 = color
		decal.Transparency = solid + (1 - solid) * math.max(0, a * 1.6 - 0.6)
	end)
end

-- Burnt ground with a hot heart that cools down first.
function Fx.burnt(position: Vector3, radius: number, seconds: number, delay: number?, hot: Color3?)
	Fx.scar(position, radius, C(8, 6, 8), seconds, delay)
	if hot and not Effects.isSlow() then
		emit(delay or 0, seconds * 0.45, "Plate", hot, nil, function(p, a)
			p.Size = V3(radius * 2, 0.05, radius * 2)
			p.CFrame = CF(position.X, position.Y + 0.52, position.Z)
			local decal = p.Decal
			decal.Texture = GLOW
			decal.Color3 = hot
			decal.Transparency = 0.2 + 0.8 * a
		end)
	end
end

-- Jagged glowing cracks running out from a hit: white hot and thin, cooling down to black from the ends inwards.
local COLD = C(18, 12, 14)
function Fx.cracks(
	position: Vector3,
	radius: number,
	color: Color3,
	seconds: number,
	delay: number?,
	n: number?
)
	local slow = Effects.isSlow()
	local arms = Effects.count(n or 5)
	local pieces = if slow then 2 else 4
	local start = math.random() * 6
	local base = 0.34 * math.clamp(radius / 8, 0.55, 1.5)
	Fx.scar(position, radius * 0.55, C(10, 7, 9), seconds * 1.6, delay, 0.75)
	for i = 1, arms do
		local angle = start + (i + rand(-0.3, 0.3)) / arms * math.pi * 2
		local from = V3(position.X, position.Y + 0.42, position.Z) + Fx.flat(angle) * radius * 0.08
		local reach = radius * rand(0.5, 0.95) / pieces
		local side = if i % 2 == 0 then 1 else -1
		for piece = 1, pieces do
			side = -side
			local to = from + Fx.flat(angle + side * rand(0.35, 0.8)) * reach
			local width = base * (1 - (piece - 1) / pieces * 0.85)
			local cf = CFrame.lookAt((from + to) / 2, to)
			local length = (to - from).Magnitude + width * 0.5
			local life = seconds * (1 - (piece - 1) / pieces * 0.5)
			emit((delay or 0) + piece * 0.025, life, "Block", color, Neon, function(p, a)
				p.Size = V3(width * (1 - a * 0.7), 0.05, length)
				p.CFrame = cf
				p.Color = color:Lerp(COLD, a)
				p.Transparency = math.max(0, a * 1.5 - 0.5)
			end)
			from = to
		end
	end
end

-- A sharp spike that stabs out of the ground, stays and sinks back.
function Fx.spike(
	position: Vector3,
	height: number,
	width: number,
	color: Color3,
	material: any,
	hold: number,
	delay: number?,
	lean: Vector3?
)
	local tilt = if lean
		then CFrame.lookAlong(Vector3.zero, lean) * ANG(-rand(0.25, 0.6), 0, 0)
		else ANG(rand(-0.4, 0.4), rand(0, 6), rand(-0.4, 0.4))
	local base = CF(position) * tilt
	local total = 0.09 + hold + 0.25
	-- two wedges back to back make a blade
	for side = 0, if Effects.isSlow() then 0 else 1 do
		local turn = ANG(0, side * math.pi, 0)
		emit(delay or 0, total, "Wedge", color, material, function(p, a)
			local t = a * total
			local up = math.min(t / 0.09, 1)
			local h = height * (up + 0.12 * math.sin(up * math.pi)) * math.min((total - t) / 0.25, 1)
			p.Size = V3(width, math.max(h, 0.1), width * 0.8)
			p.CFrame = base * CF(0, h / 2 - 0.2, 0) * turn * CF(0, 0, -width * 0.4)
			p.Transparency = 0
		end)
	end
end

-- Thorned root: a dark stem that tapers and curls, with a glowing thorn at the end.
function Fx.root(position: Vector3, height: number, width: number, hold: number, delay: number?, tip: Color3?)
	local yaw = ANG(0, math.random() * 6, 0)
	local bend = rand(0.22, 0.42)
	local total = 0.14 + hold + 0.3
	local pieces = if Effects.isSlow() then 2 else 4
	local length = height / pieces
	for i = 1, pieces do
		local last = i == pieces
		local thick = width * (1 - (i - 1) / pieces * 0.8) * 1.3
		local color = if last then tip or C(96, 150, 52) else C(58, 40, 34):Lerp(C(26, 18, 20), i / pieces)
		emit(delay or 0, total, "Egg", color, if last then Neon else Enum.Material.Wood, function(p, a)
			local t = a * total
			local grow = math.min(t / 0.14, 1) * math.min((total - t) / 0.3, 1)
			local sway = math.sin(t * 7 + i) * 0.05
			local cf = CF(position - V3(0, height * (1 - grow), 0)) * yaw
			for step = 1, i - 1 do
				cf *= CF(0, length, 0) * ANG(bend + step * 0.1 + sway, 0, 0)
			end
			p.Size = if last
				then V3(thick * 0.8, length * 1.5, thick * 0.8)
				else V3(thick, length * 1.9, thick)
			p.CFrame = cf * CF(0, length / 2, 0)
			p.Transparency = 0
		end)
	end
end

-- Tentacle that rises, curls over the target and slams down.
function Fx.tentacle(
	base: Vector3,
	target: Vector3,
	height: number,
	width: number,
	color: Color3,
	glow: Color3,
	duration: number,
	delay: number?
)
	local pieces = if Effects.isSlow() then 5 else 9
	local aim = V3(target.X - base.X, 0, target.Z - base.Z)
	local yaw = if aim.Magnitude > 0.1 then CFrame.lookAlong(Vector3.zero, aim) else CFrame.identity
	local length = height / pieces
	for i = 1, pieces do
		local along = (i - 1) / (pieces - 1)
		local thick = width * (1.15 - along * 0.95)
		local last = i == pieces
		emit(
			delay or 0,
			duration,
			"Egg",
			if last then glow else color:Lerp(glow, along * 0.35),
			if last then Neon else Enum.Material.SmoothPlastic,
			function(p, a)
				local rise = math.sin(math.min(a / 0.3, 1) * math.pi / 2) * math.min((1 - a) / 0.25, 1)
				-- first leaning back, then whipping forward
				local curl = if a < 0.4
					then -0.16 * (a / 0.4)
					else -0.16 + math.min((a - 0.4) / 0.12, 1) * 0.5
				local cf = CF(base - V3(0, height * (1 - rise), 0)) * yaw
				for step = 1, i - 1 do
					cf *= CF(0, length, 0) * ANG(
						-curl * (0.45 + step / pieces * 1.3) + math.sin(a * 14 + step) * 0.06,
						0,
						math.sin(a * 9 + step * 0.8) * 0.12
					)
				end
				p.Size = V3(thick, length * 1.9, thick)
				p.CFrame = cf * CF(0, length / 2, 0)
				p.Transparency = 0
			end
		)
	end
end

-- A chain between two moving points: getEnds(a) returns where it starts and ends.
function Fx.chain(
	duration: number,
	thickness: number,
	color: Color3,
	glow: Color3,
	delay: number?,
	getEnds: (number) -> (Vector3, Vector3)
)
	local links = if Effects.isSlow() then 1 else 9
	for i = 1, links do
		local flat = i % 2 == 0
		emit(delay or 0, duration, "Block", color, Enum.Material.Metal, function(p, a)
			local from, to = getEnds(a)
			local a0, a1 = from:Lerp(to, (i - 1) / links), from:Lerp(to, i / links)
			local length = (a1 - a0).Magnitude
			if length < 0.05 then
				p.Transparency = 1
				return
			end
			p.Transparency = 0
			p.Size = V3(
				thickness * (if flat then 1.3 else 0.35),
				thickness * (if flat then 0.35 else 1.3),
				length * 0.92
			)
			p.CFrame = CFrame.lookAt((a0 + a1) / 2, a1)
		end)
	end
	-- a spell runs through the links
	emit(delay or 0, duration, "Block", glow, Neon, function(p, a)
		local from, to = getEnds(a)
		local length = (to - from).Magnitude
		if length < 0.05 then
			p.Transparency = 1
			return
		end
		p.Transparency = 0.15 + 0.5 * a
		p.Size = V3(thickness * 0.3, thickness * 0.3, length)
		p.CFrame = CFrame.lookAt((from + to) / 2, to)
	end)
end

-- Column of light.
function Fx.pillar(
	position: Vector3,
	color: Color3,
	height: number,
	width: number,
	duration: number,
	delay: number?
)
	emit(delay or 0, duration, "Cylinder", color, Neon, function(p, a)
		local h = height * math.min(a * 6, 1)
		local w = width * (1 - a) ^ 1.5
		p.Size = V3(math.max(h, 0.1), w, w)
		p.CFrame = CF(position + V3(0, h / 2, 0)) * UPRIGHT
		p.Transparency = 0.55 + 0.45 * a
	end)
end

-- The complete explosion: light, fire, smoke, shockwave, sparks and a scar.
function Fx.explosion(position: Vector3, radius: number, color: Color3?, scar: boolean?)
	local hot = color or C(255, 150, 60)
	local size = radius / 4
	Bursts.at("glow", position, hot, radius * 0.5)
	if color then
		Bursts.at("blast", position, color, radius * 0.28)
	else
		Bursts.at("fireball", position, nil, radius * 0.28)
	end
	Bursts.at("ring", V3(position.X, 0.5, position.Z), hot, radius * 1.1)
	Bursts.at("smoke", position, nil, radius * 0.22, 3)
	Bursts.at("sparks", position, hot, size * 1.5)
	Fx.light(position + V3(0, 2, 0), hot, radius * 3, 2.5, 0.3)
	if scar then
		Fx.burnt(V3(position.X, 0, position.Z), radius * 0.8, 3.5, 0, hot)
	end
end

return Fx
