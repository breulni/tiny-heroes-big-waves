-- What the blows and skills of the players' own heroes look like. The avatar itself is moved by FighterView.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local FighterFx = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local Slate = Enum.Material.Slate
local ROCK = C(66, 60, 64)
local LIFT = V3(0, 0.5, 0)
local EMBER, WHITE_HOT = C(255, 130, 50), C(255, 236, 200)
local LEAF, PALE = C(130, 255, 120), C(225, 255, 205)
local HOLY, PURE = C(255, 208, 96), C(255, 246, 214)

-- mine = the player's own blow: it shakes harder and bites for a few frames.
local function bite(mine: boolean, hits: number, shake: number, color: Color3?)
	Shake.add(if not mine then shake * 0.2 elseif hits > 0 then shake else shake * 0.4, 0.35)
	if mine and hits > 0 and color then
		ScreenFlash.show(color, 0.3, 0.14)
		Effects.after(0.02, function()
			Effects.slowMotion(math.min(0.05 + hits * 0.012, 0.12), 0.04)
		end)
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
	Bursts.at("dust", spot, nil, 1.4, if heavy then 14 else 6)
	if hits > 0 then
		Bursts.at("sparks", spot + V3(0, 2, 0), C(255, 214, 130), 1.5, if heavy then 22 else 10)
	end
	Fx.debris(spot, C(74, 66, 66), if heavy then 7 else 3, 0.8, 18, 0.55)
	if not heavy then
		return
	end
	local slabs = Effects.count(7)
	for i = 1, slabs do
		local out = Fx.flat((i + Fx.rand(-0.25, 0.25)) / slabs * math.pi * 2)
		local size = Fx.rand(0.8, 1.25)
		Fx.spike(spot + out * radius * 0.6, 3.4 * size, 1.4 * size, ROCK, Slate, 0.5, 0.015 * (i % 3), out)
	end
	Bursts.at("glow", spot + V3(0, 2, 0), color, radius * 1.4)
	Fx.cracks(spot, radius * 1.1, color, 1.3, 0, 6)
	Fx.scar(spot, radius * 0.65, C(8, 7, 9), 2.5)
end

function FighterFx.Earthbreaker(spot: Vector3, radius: number, mine: boolean, hits: number)
	bite(mine, math.max(hits, 1), 1.9, EMBER)
	for ring = 1, 2 do
		local slabs = Effects.count(5 + ring * 5)
		for i = 1, slabs do
			local out = Fx.flat((i + Fx.rand(-0.3, 0.3)) / slabs * math.pi * 2)
			local size = Fx.rand(0.8, 1.3) * (0.7 + ring * 0.35)
			local at = spot + out * radius * (0.28 + ring * 0.3)
			Fx.spike(at, 5 * size, 2 * size, ROCK, Slate, 0.9, ring * 0.05, out)
		end
	end
	Fx.explosion(spot + V3(0, 1.5, 0), radius * 0.6, nil, false)
	Bursts.at("ring", spot + LIFT, EMBER, radius * 1.3)
	Bursts.at("ring", spot + LIFT, WHITE_HOT, radius * 0.9)
	Bursts.at("embers", spot + V3(0, 1, 0), EMBER, 2, 26)
	Fx.debris(spot, C(70, 36, 26), 12, 1.2, 30, 0.9, 0, Enum.Material.CrackedLava)
	Fx.cracks(spot, radius * 1.1, EMBER, 2.4, 0, 9)
	Fx.scar(spot, radius * 0.8, C(8, 7, 9), 4)
	Fx.light(spot + V3(0, 5, 0), EMBER, 44, 6, 0.5)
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

function FighterFx.arrowHit(at: Vector3, heavy: boolean, color: Color3)
	Bursts.at("sparks", at, color, if heavy then 1.7 else 1, if heavy then 16 else 7)
	if heavy then
		Bursts.at("blast", at, color, 2.2)
	end
end

-- The circle that shows where the arrows are going to fall.
function FighterFx.ArrowStorm(spot: Vector3, radius: number, mine: boolean)
	Bursts.at("rune", spot + LIFT, LEAF, radius * 1.2)
	Bursts.at("ring", spot + LIFT, LEAF, radius * 1.3)
	Fx.light(spot + V3(0, 8, 0), LEAF, 40, 3, 2)
	Shake.add(if mine then 0.4 else 0.1, 0.4)
end

function FighterFx.rain(spot: Vector3, radius: number, mine: boolean)
	for i = 1, Effects.count(9) do
		local at = spot + Fx.randomFlat() * radius * math.sqrt(math.random())
		local wait = i * 0.03
		Fx.shot(at + V3(-7, 42, 4), at, 0, 0.5, PALE, Enum.Material.Neon, LEAF, 0.16, wait)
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
	Fx.shot(from, to, 1.2, if heavy then 2.2 else 1.3, WHITE_HOT, Enum.Material.Neon, color, seconds)
	Fx.light(from, color, 16, 4, 0.2)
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
	Bursts.at("ring", V3(at.X, at.Y - 2, at.Z), color, radius * (if heavy then 1.4 else 1))
	Bursts.at("sparks", at, color, 1.4, if heavy then 22 else 10)
	if heavy then
		Bursts.at("embers", at, color, 1.8, 20)
		Fx.cracks(V3(at.X, at.Y - 2.4, at.Z), radius, color, 0.9, 0, 5)
		Fx.light(at + V3(0, 3, 0), color, 30, 3, 0.3)
	end
end

-- The rock falls for `seconds`; a ring on the ground shows where.
function FighterFx.meteorFalls(spot: Vector3, radius: number, seconds: number, mine: boolean)
	Bursts.at("rune", spot + LIFT, EMBER, radius * 1.1)
	Bursts.at("ring", spot + LIFT, EMBER, radius * 1.4)
	Fx.shot(spot + V3(-26, 78, 14), spot, 0, 9, C(96, 44, 26), Enum.Material.CrackedLava, EMBER, seconds)
	Fx.light(spot + V3(0, 14, 0), EMBER, 44, 2, seconds + 0.2)
	Shake.add(if mine then 0.5 else 0.12, seconds)
end

function FighterFx.meteorLands(spot: Vector3, radius: number, mine: boolean, hits: number)
	bite(mine, math.max(hits, 1), 2.3, EMBER)
	Fx.explosion(spot + V3(0, 2, 0), radius * 0.95, nil, true)
	Bursts.at("ring", spot + LIFT, WHITE_HOT, radius * 1.5)
	Bursts.at("embers", spot + V3(0, 1, 0), EMBER, 2.4, 34)
	Fx.debris(spot, C(80, 40, 28), 16, 1.6, 38, 1, 0, Enum.Material.CrackedLava)
	Fx.cracks(spot, radius * 1.1, EMBER, 2.6, 0, 10)
	local slabs = Effects.count(10)
	for i = 1, slabs do
		local out = Fx.flat((i + Fx.rand(-0.3, 0.3)) / slabs * math.pi * 2)
		Fx.spike(spot + out * radius * 0.65, Fx.rand(3, 6), Fx.rand(1.6, 2.6), ROCK, Slate, 1, 0.02, out)
	end
end

-- Bright ground: pillars around it, and a ring of light with every beat.
function FighterFx.HolyGround(spot: Vector3, radius: number, mine: boolean)
	bite(mine, 1, 1, HOLY)
	Bursts.at("rune", spot + LIFT, HOLY, radius * 1.3)
	Bursts.at("ring", spot + LIFT, PURE, radius * 1.3)
	local count = Effects.count(8)
	for i = 1, count do
		Fx.pillar(spot + Fx.flat(i / count * math.pi * 2) * radius * 0.92, HOLY, 22, 1.4, 1.1, i * 0.03)
	end
	Fx.pillar(spot, PURE, 44, 3, 0.8)
	Fx.light(spot + V3(0, 8, 0), HOLY, 42, 1.8, 1.2)
end

function FighterFx.holyBeat(spot: Vector3, radius: number)
	Bursts.at("ring", spot + LIFT, HOLY, radius * 1.15)
	Bursts.at("embers", spot + V3(0, 1, 0), HOLY, radius / 7, 12)
	Fx.pillar(spot + Fx.randomFlat() * radius * 0.7, HOLY, 14, 1.2, 0.6)
	Fx.light(spot + V3(0, 5, 0), HOLY, 32, 1.2, 0.45)
end

-- The heavy blow of a Paladin comes with a flash from above.
function FighterFx.smite(spot: Vector3, color: Color3)
	Fx.pillar(spot, color, 34, 3, 0.45)
	Bursts.at("glow", spot + V3(0, 3, 0), color, 14)
end

-- A deadly blow that did not count.
function FighterFx.saved(spot: Vector3, mine: boolean)
	Fx.pillar(spot, PURE, 40, 5, 0.9)
	Bursts.at("ring", spot + LIFT, HOLY, 14)
	if mine then
		ScreenFlash.show(HOLY, 0.4, 0.4)
	end
end

-- A hero is beaten, or on its feet again.
function FighterFx.down(spot: Vector3, color: Color3, mine: boolean)
	Bursts.at("blast", spot + V3(0, 3, 0), color, 4)
	Bursts.at("smoke", spot + V3(0, 2, 0), nil, 2.4, 5)
	Fx.pillar(spot, color, 30, 2.6, 0.7)
	if mine then
		ScreenFlash.show(C(200, 20, 20), 0.7, 0.5)
		Shake.add(1.2, 0.6)
	end
end

function FighterFx.up(spot: Vector3, color: Color3)
	Fx.pillar(spot, color, 26, 3.2, 0.6)
	Bursts.at("ring", spot + LIFT, color, 10)
	Bursts.at("embers", spot + V3(0, 2, 0), color, 1.5, 18)
end

return FighterFx
