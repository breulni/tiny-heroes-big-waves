-- What the blows and skills of the players' own heroes look like. The avatar itself is moved by FighterView.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)
local Signs = require(script.Parent.Signs)

local FighterFx = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local Slate = Enum.Material.Slate
local ROCK = C(66, 60, 64)
local LIFT = V3(0, 0.5, 0)
local EMBER = C(255, 130, 50)
local GLOW = C(255, 184, 70)
local LEAF, PALE = C(130, 255, 120), C(170, 250, 140)
local HOLY = C(255, 196, 80)

-- mine = the player's own blow: it shakes harder and bites for a few frames.
local function bite(mine: boolean, hits: number, shake: number, color: Color3?)
	Shake.add(if not mine then shake * 0.2 elseif hits > 0 then shake else shake * 0.4, 0.35)
	if mine and hits > 0 and color then
		ScreenFlash.show(color, 0.25, 0.12)
	end
end

-- A wave of low, sharp stones that runs outward over the ground and is gone within 0.7 seconds. Nothing of it
-- comes above the knee of a hero and the middle stays open.
local SHARD_TIME = 0.7
local function shards(spot: Vector3, from: number, to: number, count: number)
	local n = Effects.count(count)
	local start = math.random() * math.pi * 2
	for i = 1, n do
		local out = Fx.flat(start + (i + Fx.rand(-0.2, 0.2)) / n * math.pi * 2)
		local height, width = Fx.rand(0.8, 1.4), Fx.rand(1, 1.6)
		local turn = CFrame.lookAlong(Vector3.zero, -out) * CFrame.Angles(0, Fx.rand(-0.5, 0.5), 0)
		local shape = if i % 2 == 0 then "Wedge" else "CornerWedge"
		Effects.emit(0, SHARD_TIME, shape, ROCK, Slate, function(p, a)
			local ahead = 1 - (1 - a) ^ 2
			local h = height * math.min(a * 7, 1) * math.min((1 - a) * 3.5, 1)
			p.Size = V3(width, math.max(h, 0.05), width * 1.2)
			p.CFrame = CFrame.new(spot + out * (from + (to - from) * ahead) + V3(0, h / 2, 0)) * turn
			p.Transparency = 0
		end)
	end
end

-- Teeth of rock that burst out of the ground in a circle and lean outward. The ones behind the spot are tall, the ones
-- between the camera and the hero stay low: a big shape that never hides who made it. `tip` is the glowing edge.
local function teeth(spot: Vector3, radius: number, count: number, tall: number, stone: Color3, tip: Color3)
	local look = workspace.CurrentCamera.CFrame.LookVector
	local away = Vector3.new(look.X, 0, look.Z)
	away = if away.Magnitude > 0.01 then away.Unit else Vector3.zAxis
	local n = Effects.count(count)
	local start = math.random() * math.pi * 2
	for i = 1, n do
		local out = Fx.flat(start + (i + Fx.rand(-0.25, 0.25)) / n * math.pi * 2)
		local far = (out:Dot(away) + 1) / 2 -- 1 behind the hero, 0 right in front of the camera
		local height = (0.9 + (tall - 0.9) * far * far) * Fx.rand(0.8, 1.15)
		local width = Fx.rand(1.4, 2.1) * (0.6 + far * 0.5)
		local at = spot + out * radius * Fx.rand(0.72, 1)
		local lean = CFrame.lookAlong(at, out) * CFrame.Angles(-math.rad(Fx.rand(16, 30)), 0, 0)
		for layer = 1, 2 do
			local glows = layer == 2
			local color = if glows then tip else stone
			local material = if glows then Enum.Material.Neon else Slate
			Effects.emit(i % 4 * 0.025, 1.15, "CornerWedge", color, material, function(p, a)
				local up = math.min(a * 9, 1) * math.min((1 - a) * 4, 1)
				local thick = if glows then width * 0.35 else width
				local h = math.max(height * up * (if glows then 0.8 else 1), 0.05)
				p.Size = V3(thick, h, thick)
				p.CFrame = lean * CFrame.new(0, h / 2 - 0.3, if glows then -width * 0.38 else 0)
				p.Transparency = 0
			end)
		end
	end
end

-- A thick circle on the ground that shoots out to `radius`, stays for `seconds` and fades. Never red: red is danger.
local function zone(spot: Vector3, radius: number, color: Color3, seconds: number)
	local ring = Signs.ring(color, 12)
	local line = (ring :: any).Face.Circle.Line
	local done = false
	Effects.animate(seconds, function(a)
		if done then
			return false
		end
		local t = a * seconds
		Signs.lay(ring, spot + V3(0, 0.45, 0), math.max(1, radius * (1 - (1 - math.min(t / 0.22, 1)) ^ 3)))
		line.Transparency = math.clamp((a - 0.6) / 0.4, 0, 1)
		if a >= 1 then
			done = true
			line.Transparency = 0
			Signs.drop(ring)
		end
		return true
	end)
end

-- A narrow crack that glows and cools down: `arms` times two short pieces.
local function crack(spot: Vector3, radius: number, color: Color3, arms: number, seconds: number)
	local start = math.random() * math.pi * 2
	for i = 1, Effects.count(arms) do
		local angle = start + (i + Fx.rand(-0.25, 0.25)) / arms * math.pi * 2
		local from = spot + Fx.flat(angle) * radius * 0.18 + V3(0, 0.42, 0)
		for piece = 1, 2 do
			local bent = angle + (if piece == 1 then 0.35 else -0.35)
			local to = from + Fx.flat(bent) * radius * 0.3
			local frame = CFrame.lookAt((from + to) / 2, to)
			local length = (to - from).Magnitude
			local width = if piece == 1 then 0.32 else 0.18
			Effects.emit(piece * 0.03, seconds, "Block", color, Enum.Material.Neon, function(p, a)
				p.Size = V3(width * (1 - a * 0.6), 0.05, length)
				p.CFrame = frame
				p.Color = color:Lerp(ROCK, a)
				p.Transparency = math.max(0, a * 2 - 1)
			end)
			from = to
		end
	end
end

-- The greatsword lands. The first two throw dust and sparks, the third tears the road open.
function FighterFx.cleave(
	spot: Vector3,
	radius: number,
	heavy: boolean,
	mine: boolean,
	hits: number,
	color: Color3
)
	bite(mine, hits, if heavy then 1 else 0.45, if heavy then color else nil)
	Bursts.at("ring", spot + LIFT, color, radius * (if heavy then 1.2 else 0.8))
	Bursts.at("dust", spot, nil, 1.1, if heavy then 10 else 5)
	if hits > 0 then
		Bursts.at("sparks", spot + V3(0, 2, 0), C(255, 190, 90), 1.2, if heavy then 16 else 8)
	end
	Fx.debris(spot, C(74, 66, 66), if heavy then 4 else 2, 0.45, 13, 0.45)
	if heavy then
		shards(spot, radius * 0.4, radius * 0.95, 6)
		crack(spot, radius, color, 3, 0.9)
		Fx.scar(spot, radius * 0.5, C(8, 7, 9), 2)
	end
end

function FighterFx.Earthbreaker(spot: Vector3, radius: number, mine: boolean, hits: number)
	bite(mine, math.max(hits, 1), 1.9, EMBER)
	teeth(spot, radius * 0.8, 14, 7, ROCK, EMBER)
	zone(spot, radius, GLOW, 0.9)
	shards(spot, 4, radius * 0.9, 8)
	crack(spot, radius, EMBER, 5, 1.6)
	Bursts.at("ring", spot + LIFT, EMBER, radius)
	Bursts.at("dust", spot, nil, 2, 12)
	Bursts.at("shards", spot + LIFT, C(120, 104, 96), 0.8, 14)
	Bursts.at("embers", spot + V3(0, 0.6, 0), EMBER, 0.9, 10)
	Fx.scar(spot, radius * 0.5, C(8, 7, 9), 3)
	Fx.light(spot + V3(0, 3, 0), EMBER, 34, 3, 0.7)
end

-- Seconds an arrow is on its way.
function FighterFx.flight(from: Vector3, to: Vector3): number
	return math.clamp((to - from).Magnitude / 230, 0.04, 0.22)
end

function FighterFx.arrow(from: Vector3, to: Vector3, heavy: boolean, mine: boolean, color: Color3)
	local seconds = FighterFx.flight(from, to)
	Fx.shot(from, to, 0, if heavy then 0.75 else 0.45, PALE, Enum.Material.Neon, color, seconds)
	Fx.beam(from, to, if heavy then 0.42 else 0.2, color, 0.16)
	Bursts.at("sparks", from, color, 0.7, 5)
	Shake.add(if mine then (if heavy then 0.35 else 0.12) else 0.03, 0.2)
end

function FighterFx.arrowHit(at: Vector3, heavy: boolean, color: Color3, mine: boolean?)
	if mine then
		Shake.add(if heavy then 0.35 else 0.1, 0.18)
	end
	Bursts.at("sparks", at, color, if heavy then 1.7 else 1, if heavy then 16 else 7)
	if heavy then
		Bursts.at("blast", at, color, 2.2)
	end
end

-- The circle that shows where the arrows are going to fall.
function FighterFx.ArrowStorm(spot: Vector3, radius: number, mine: boolean)
	zone(spot, radius, LEAF, 2.4)
	Bursts.at("rune", spot + LIFT, LEAF, radius)
	Bursts.at("ring", spot + LIFT, LEAF, radius)
	Fx.light(spot + V3(0, 6, 0), LEAF, 28, 1.2, 2)
	Shake.add(if mine then 0.4 else 0.1, 0.4)
end

function FighterFx.rain(spot: Vector3, radius: number, mine: boolean)
	for i = 1, Effects.count(18) do
		local at = spot + Fx.randomFlat() * radius * math.sqrt(math.random())
		local wait = i * 0.017
		Fx.shot(at + V3(-7, 42, 4), at, 0, 0.95, PALE, Enum.Material.Neon, LEAF, 0.16, wait)
		if i % 3 == 0 then
			Effects.after(wait + 0.16, function()
				Bursts.at("sparks", at + LIFT, LEAF, 1.1, 6)
				Bursts.at("dust", at, nil, 1, 3)
			end)
		end
	end
	Shake.add(if mine then 0.3 else 0.08, 0.25)
end

-- A bolt of the Mage: a burning ball with a thin light in front of it, that bursts on the horde.
function FighterFx.bolt(from: Vector3, to: Vector3, heavy: boolean, mine: boolean, color: Color3)
	local seconds = FighterFx.flight(from, to) * 1.6
	Bursts.at("sparks", from, color, 0.9, 6)
	Fx.shot(from, to, 1.2, if heavy then 1.7 else 1.1, color, Enum.Material.Neon, color, seconds)
	Fx.light(from, color, 12, 2, 0.2)
	Shake.add(if mine then (if heavy then 0.3 else 0.1) else 0.03, 0.2)
end

function FighterFx.boltHit(
	at: Vector3,
	radius: number,
	heavy: boolean,
	mine: boolean,
	hits: number,
	color: Color3
)
	bite(mine, hits, if heavy then 0.9 else 0.3, if heavy then color else nil)
	Bursts.at("blast", at, color, radius * (if heavy then 0.32 else 0.2))
	Bursts.at("ring", V3(at.X, at.Y - 2, at.Z), color, radius * (if heavy then 1.1 else 0.8))
	Bursts.at("sparks", at, color, 1.4, if heavy then 22 else 10)
	if heavy then
		Bursts.at("embers", at, color, 1.8, 20)
		crack(V3(at.X, at.Y - 2.6, at.Z), radius, color, 3, 0.9)
		Fx.light(at + V3(0, 3, 0), color, 20, 1.5, 0.3)
	end
end

-- The rock falls for `seconds`; a ring on the ground shows where.
function FighterFx.meteorFalls(spot: Vector3, radius: number, seconds: number, mine: boolean)
	zone(spot, radius, GLOW, seconds + 0.3)
	Bursts.at("rune", spot + LIFT, EMBER, radius * 0.9)
	Bursts.at("ring", spot + LIFT, EMBER, radius)
	Fx.shot(spot + V3(-26, 78, 14), spot, 0, 8, C(96, 44, 26), Enum.Material.CrackedLava, EMBER, seconds)
	Fx.light(spot + V3(0, 10, 0), EMBER, 30, 1.2, seconds + 0.2)
	Shake.add(if mine then 0.5 else 0.12, seconds)
end

function FighterFx.meteorLands(spot: Vector3, radius: number, mine: boolean, hits: number)
	bite(mine, math.max(hits, 1), 2.3, EMBER)
	-- a ring of low fire rather than one ball over everything
	local start = math.random() * math.pi * 2
	for i = 1, Effects.count(4) do
		local out = Fx.flat(start + i * math.pi / 2)
		Bursts.at("fireball", spot + out * radius * 0.45 + V3(0, 1.2, 0), nil, 3.4, 2)
	end
	-- and it keeps burning for a moment
	task.delay(0.3, function()
		for i = 1, Effects.count(4) do
			local out = Fx.flat(start + 0.8 + i * math.pi / 2)
			Bursts.at("fireball", spot + out * radius * 0.6 + V3(0, 1, 0), nil, 2.6, 2)
		end
	end)
	Bursts.at("ring", spot + LIFT, EMBER, radius * 1.1)
	Bursts.at("embers", spot + V3(0, 1, 0), EMBER, 1.5, 18)
	Bursts.at("smoke", spot + V3(0, 1, 0), nil, 1.8, 3)
	teeth(spot, radius * 0.75, 14, 8, C(132, 92, 78), EMBER)
	zone(spot, radius * 1.05, GLOW, 1)
	Fx.pillar(spot, EMBER, 34, radius * 0.5, 0.55)
	crack(spot, radius, EMBER, 5, 1.8)
	Fx.scar(spot, radius * 0.6, C(8, 7, 9), 3.5)
	Fx.light(spot + V3(0, 4, 0), EMBER, 34, 2.5, 0.4)
end

-- Holy ground: low posts of light around it, and a ring of light with every beat.
function FighterFx.HolyGround(spot: Vector3, radius: number, mine: boolean)
	zone(spot, radius, HOLY, 1.6)
	bite(mine, 1, 1, HOLY)
	Bursts.at("rune", spot + LIFT, HOLY, radius)
	Bursts.at("ring", spot + LIFT, HOLY, radius)
	local count = Effects.count(8)
	for i = 1, count do
		Fx.pillar(spot + Fx.flat(i / count * math.pi * 2) * radius * 0.92, HOLY, 13, 1, 1.3, i * 0.03)
	end
	Fx.light(spot + V3(0, 6, 0), HOLY, 32, 1, 1.2)
end

function FighterFx.holyBeat(spot: Vector3, radius: number)
	Bursts.at("ring", spot + LIFT, HOLY, radius * 0.9)
	Bursts.at("embers", spot + V3(0, 1, 0), HOLY, radius / 10, 8)
	Fx.pillar(spot + Fx.randomFlat() * radius * 0.7, HOLY, 6, 0.5, 0.6)
	Fx.light(spot + V3(0, 4, 0), HOLY, 24, 0.7, 0.45)
end

-- The heavy blow of a Paladin comes with a flash from above.
function FighterFx.smite(spot: Vector3, color: Color3)
	Fx.pillar(spot, color, 20, 1.6, 0.35)
	Bursts.at("glow", spot + V3(0, 2, 0), color, 6)
end

-- A deadly blow that did not count.
function FighterFx.saved(spot: Vector3, mine: boolean)
	Fx.pillar(spot, HOLY, 24, 2.6, 0.9)
	Bursts.at("ring", spot + LIFT, HOLY, 10)
	if mine then
		ScreenFlash.show(HOLY, 0.4, 0.4)
	end
end

-- A hero is beaten, or on its feet again.
function FighterFx.down(spot: Vector3, color: Color3, mine: boolean)
	Bursts.at("blast", spot + V3(0, 3, 0), color, 2.5)
	Bursts.at("smoke", spot + V3(0, 2, 0), nil, 2, 4)
	Fx.pillar(spot, color, 20, 1.6, 0.7)
	if mine then
		ScreenFlash.show(C(200, 20, 20), 0.7, 0.5)
		Shake.add(1.2, 0.6)
	end
end

function FighterFx.up(spot: Vector3, color: Color3)
	Fx.pillar(spot, color, 18, 2, 0.6)
	Bursts.at("ring", spot + LIFT, color, 7)
	Bursts.at("embers", spot + V3(0, 2, 0), color, 1.2, 14)
end

return FighterFx
