-- The moments around the crystal: a leak, the Last Stand, relics, the end of a run.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local RunMoments = {}

local V3, CF = Vector3.new, CFrame.new
local C = Color3.fromRGB
local after = Effects.after
local LIFT, GEM = V3(0, 0.5, 0), V3(0, 6, 0)
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local WHITE = Color3.new(1, 1, 1)
local CRYSTAL, BLOOD, GOLD = C(80, 200, 255), C(255, 40, 44), C(255, 196, 84)

-- A monster reached the crystal.
function RunMoments.leak(crystal: Vector3)
	Bursts.at("glow", crystal + GEM, BLOOD, 16)
	Bursts.at("ring", crystal + LIFT, BLOOD, 11)
	Bursts.at("shards", crystal + GEM, CRYSTAL, 1.2, 12)
	Bursts.at("sparks", crystal + GEM, BLOOD, 1.6, 12)
	Fx.light(crystal + GEM, BLOOD, 40, 6, 0.5)
	ScreenFlash.show(BLOOD, 0.5, 0.3)
	Shake.add(0.45)
end

-- The crystal throws everything back.
function RunMoments.lastStand(crystal: Vector3)
	ScreenFlash.show(CRYSTAL, 1, 0.6)
	Shake.add(1.3, 1.2)
	Fx.pillar(crystal, CRYSTAL, 90, 9, 1.1)
	Fx.pillar(crystal, WHITE, 90, 4, 0.9)
	Bursts.at("blast", crystal + GEM, CRYSTAL, 8, 9)
	Bursts.at("embers", crystal + GEM, CRYSTAL, 2.4, 34)
	Fx.light(crystal + GEM, CRYSTAL, 60, 9, 1)
	Fx.cracks(crystal, 16, CRYSTAL, 2.5, 0, 9)
	-- a wall of light that rolls over the whole field
	for wave = 0, if Effects.isSlow() then 0 else 2 do
		Effects.emit(wave * 0.13, 0.85, "Cylinder", CRYSTAL, Enum.Material.ForceField, function(p, a)
			local d = 8 + 190 * (1 - (1 - a) ^ 2)
			p.Size = V3(7 * (1 - a) + 0.2, d, d)
			p.CFrame = CF(crystal + V3(0, 2, 0)) * FLAT
			p.Transparency = -0.6 + 1.6 * a
		end)
		after(wave * 0.13, function()
			Bursts.at("ring", crystal + LIFT, CRYSTAL, 34 - wave * 8)
		end)
	end
end

function RunMoments.over(crystal: Vector3, won: boolean)
	if won then
		ScreenFlash.show(GOLD, 0.8, 0.6)
		Fx.pillar(crystal, GOLD, 90, 7, 1.6)
		for i = 0, 2 do
			after(i * 0.25, function()
				Bursts.at("ring", crystal + LIFT, if i == 1 then CRYSTAL else GOLD, 22)
				Bursts.at("embers", crystal + GEM, GOLD, 2.4, 26)
				Bursts.at("stars", crystal + GEM, GOLD, 3, 8)
			end)
		end
		return
	end
	ScreenFlash.show(BLOOD, 1, 0.8)
	Shake.add(1.4, 1.6)
	Bursts.at("blast", crystal + GEM, CRYSTAL, 9, 10)
	Bursts.at("shards", crystal + GEM, CRYSTAL, 2.4, 34)
	Bursts.at("ring", crystal + LIFT, CRYSTAL, 26)
	Fx.debris(crystal + GEM, CRYSTAL, 14, 1.4, 30, 1.3, 0, Enum.Material.Glass)
	Fx.cracks(crystal, 18, BLOOD, 4, 0, 9)
	Fx.scar(crystal, 14, C(8, 6, 8), 8)
end

-- A relic joins the team: its light rises from the crystal and lands on every hero.
function RunMoments.relic(crystal: Vector3, color: Color3, heroes: { Vector3 })
	ScreenFlash.show(color, 0.5, 0.4)
	Fx.pillar(crystal, color, 60, 5, 0.9)
	Bursts.at("ring", crystal + LIFT, color, 16)
	Bursts.at("stars", crystal + GEM, color, 3, 8)
	for i, position in heroes do
		if i > (if Effects.isSlow() then 6 else 20) then
			break
		end
		after(0.25 + i * 0.03, function()
			Bursts.at("rune", position + LIFT, color, 4.5)
			Bursts.at("embers", position + V3(0, 2, 0), color, 1.1, 7)
		end)
	end
end

-- The wave was called early: gold for nerve.
function RunMoments.early(crystal: Vector3)
	Bursts.at("ring", crystal + LIFT, GOLD, 9)
	Bursts.at("embers", crystal + GEM, GOLD, 1.6, 14)
	Bursts.at("stars", crystal + GEM, GOLD, 2, 5)
end

return RunMoments
