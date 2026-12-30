-- STRIKE: the blow a player lands as the hero they became. Two quick steps throw up the road, the third is the
-- finisher in the hero's own style. All three do the same damage.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local HeroMotion = require(script.Parent.HeroMotion)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local HeroStrikes = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local Mat = Enum.Material
local LIFT = V3(0, 0.5, 0)

local function fire(spot, radius)
	Fx.explosion(spot + V3(0, 1.5, 0), radius * 0.75, nil, false)
	Bursts.at("embers", spot, C(255, 130, 40), 1.4, 14)
	Fx.debris(spot, C(70, 36, 26), 5, 0.8, 20, 0.6, 0, Mat.CrackedLava)
end

local finish = {
	BakerBram = fire,
	DragonPupDodo = function(spot, radius, base)
		fire(spot, radius)
		for i = -1, 1 do
			local way = CFrame.lookAt(base, spot + V3(0, 0.01, 0)) * CFrame.Angles(0, i * 0.5, 0)
			local to = base + way.LookVector * radius * 2 + V3(0, 1, 0)
			Bursts.throw("breath", base + V3(0, 3, 0), to, 0.35, nil, 1.5)
		end
	end,
	BlacksmithBerta = function(spot, radius)
		Bursts.at("sparks", spot + V3(0, 1, 0), C(255, 214, 130), 2, 26)
		for i = 1, Effects.count(8) do
			local out = Fx.flat(i * math.pi / 4)
			Fx.spike(spot + out * radius * 0.6, 3.2, 1.5, C(62, 54, 58), Mat.Slate, 0.5, 0.02, out)
		end
	end,
	FisherFinn = function(spot, radius)
		local teal = C(60, 220, 230)
		Bursts.at("splash", spot, teal, 2.6, 18)
		Bursts.at("rune", spot + LIFT, teal, radius * 0.8)
		for i = 1, if Effects.isSlow() then 1 else 3 do
			Fx.tentacle(spot + Fx.flat(i * 2.1) * 4, spot, 7, 1.3, C(28, 60, 74), teal, 0.8, i * 0.03)
		end
	end,
	BeeKeeperBea = function(spot, radius)
		local middle = spot + V3(0, 1.5, 0)
		for i = 1, Effects.count(8) do
			local to = middle + Fx.flat(i * math.pi / 4) * radius + V3(0, 1.5, 0)
			Bursts.throw("hornets", middle, to, 0.4, nil, 1.6)
			Bursts.throw("swarm", middle, to, 0.4, C(255, 190, 50), 1.2, 4)
		end
	end,
	GardenerGwen = function(spot, radius)
		for i = 1, Effects.count(9) do
			local reach = radius * (if i % 2 == 0 then 0.75 else 0.4)
			Fx.root(spot + Fx.flat(i * 0.7) * reach, 5, 0.9, 0.7, i * 0.012, C(210, 60, 90))
		end
		Bursts.at("shards", spot, C(120, 230, 80), 1.2, 14)
	end,
	PiratePip = function(spot, radius)
		fire(spot, radius)
		Bursts.at("blast", spot + V3(0, 2, 0), C(90, 240, 170), 4)
	end,
	WizardWisp = function(spot, radius)
		local color = C(140, 200, 255)
		for i = 1, Effects.count(4) do
			local out = spot + Fx.flat(i * 1.6) * radius * 0.7
			Fx.bolt(out + V3(0, 16, 0), out, 0.6, color, 0.25, i * 0.03)
			Bursts.at("sparks", out, color, 1.2, 7)
		end
		Fx.light(spot + V3(0, 4, 0), color, 34, 6, 0.3)
	end,
}

-- mine = the player's own blow, which shakes harder than a teammate's.
function HeroStrikes.play(
	heroId: string,
	base: Vector3,
	spot: Vector3,
	radius: number,
	color: Color3,
	mine: boolean?,
	hits: number
)
	local last = HeroMotion.strikeStep[heroId] == 3
	Shake.add((if mine then (if hits > 0 then 1.1 else 0.6) else 0.25) * (if last then 1 else 0.75), 0.42)
	if mine and hits > 0 then
		ScreenFlash.show(color, 0.35, 0.16)
		-- the blow bites: everything you see stands still for a few frames, right after it lit up
		Effects.after(0.03, function()
			Effects.slowMotion(math.min(0.07 + hits * 0.012, 0.13), 0.04)
		end)
	end
	-- slabs of the road are thrown up around the blow
	local slabs = Effects.count(if last then 7 else 4)
	for i = 1, slabs do
		local out = Fx.flat((i + Fx.rand(-0.25, 0.25)) / slabs * math.pi * 2)
		local size = Fx.rand(0.8, 1.25)
		Fx.spike(
			spot + out * radius * 0.62,
			3.6 * size,
			1.4 * size,
			C(66, 60, 64),
			Mat.Slate,
			0.55,
			0.015 * (i % 3),
			out
		)
	end
	Bursts.at("ring", spot + LIFT, color, radius * 1.15)
	Bursts.at("glow", spot + V3(0, 2, 0), color, radius * 1.5)
	Bursts.at("dust", spot, nil, 1.8, 14)
	Fx.debris(spot, C(74, 66, 66), if last then 7 else 4, 0.9, 20, 0.6)
	if not last then
		Fx.scar(spot, radius * 0.5, C(8, 7, 9), 2)
		return
	end
	Bursts.at("ring", spot + LIFT, C(255, 236, 200), radius * 0.8)
	Fx.cracks(spot, radius * 1.15, color, 1.5, 0, 7)
	Fx.scar(spot, radius * 0.7, C(8, 7, 9), 3)
	local play = finish[heroId]
	if play then
		play(spot, radius, base)
	end
end

return HeroStrikes
