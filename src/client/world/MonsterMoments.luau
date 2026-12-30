-- What happens to and around monsters: relic hits, tricks of the dead, and bosses that break the ground.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local GroundRing = require(script.Parent.GroundRing)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local MonsterMoments = {}

local V3, CF = Vector3.new, CFrame.new
local C = Color3.fromRGB
local after = Effects.after
local LIFT, GROUND = V3(0, 0.5, 0), V3(1, 0, 1)
local Slate = Enum.Material.Slate
local BLOOD, FIRE, VIOLET, STORM = C(255, 40, 44), C(255, 120, 35), C(170, 90, 255), C(150, 205, 255)
local DARK, STONE = C(20, 18, 24), C(66, 58, 60)

-- Storm Totem: one bolt out of a clear sky.
function MonsterMoments.zap(target: Vector3)
	Fx.bolt(target + V3(3, 38, -4), target, 1.2, STORM, 0.32)
	Bursts.at("glow", target, STORM, 13)
	Bursts.at("ring", target * GROUND + LIFT, STORM, 8)
	Bursts.at("sparks", target, C(225, 240, 255), 1.7, 14)
	Fx.light(target, STORM, 40, 7, 0.25)
	Fx.scar(target * GROUND, 3.4, C(6, 8, 16), 3)
	Shake.add(0.4)
end

-- Ember Heart: a burning corpse goes off.
function MonsterMoments.burst(position: Vector3, radius: number)
	Fx.explosion(position + V3(0, 1.5, 0), radius * 0.75, nil, true)
	Bursts.at("embers", position, FIRE, 1.5, 12)
	Shake.add(0.22)
end

-- Headsman's Axe: two red cuts.
function MonsterMoments.execute(centre: Vector3, height: number)
	local reach = height * 0.75
	for _, side in { -1, 1 } do
		local from = centre + V3(-reach * side, reach, 1)
		local to = centre + V3(reach * side, -reach, 1)
		Fx.beam(from, to, 0.55, BLOOD, 0.24, if side == 1 then 0.05 else 0)
	end
	Bursts.at("sparks", centre, BLOOD, 1.3, 12)
	Bursts.at("glow", centre, BLOOD, height * 1.6)
end

function MonsterMoments.split(centre: Vector3, color: Color3, size: number)
	Bursts.at("blast", centre, color, 2.6 * size, 6)
	Bursts.at("ring", centre * GROUND + LIFT, color, 5 * size)
	Bursts.at("sparks", centre, color, 1.4 * size, 14)
	Fx.debris(centre, color:Lerp(DARK, 0.6), 6, 0.9 * size, 18, 0.6)
end

-- A child crawls out of the ground.
function MonsterMoments.crawlOut(position: Vector3, color: Color3)
	Bursts.at("dust", position, C(80, 66, 62), 1.2, 7)
	Bursts.at("ring", position + LIFT, color, 4)
	Fx.debris(position, STONE, 3, 0.6, 13, 0.5)
end

function MonsterMoments.summon(position: Vector3, color: Color3, size: number)
	Bursts.at("rune", position + LIFT, color, 6 * size)
	Bursts.at("ring", position + LIFT, color, 9 * size)
	Bursts.at("embers", position + V3(0, 2, 0), color, 1.6, 16)
	Shake.add(0.35, 0.5)
end

function MonsterMoments.enrage(centre: Vector3, height: number)
	Bursts.at("blast", centre, BLOOD, height * 0.55, 7)
	Bursts.at("ring", centre * GROUND + LIFT, BLOOD, height * 1.6)
	Bursts.at("sparks", centre, BLOOD, 2, 18)
	Fx.light(centre, BLOOD, 45, 7, 0.6)
	ScreenFlash.show(BLOOD, 0.45, 0.4)
	Shake.add(0.7, 0.8)
end

-- Violet fire around something that should have stayed dead.
function MonsterMoments.revive(position: Vector3, height: number)
	Fx.pillar(position, VIOLET, height * 2.6, height * 0.45, 0.8)
	Bursts.at("rune", position + LIFT, VIOLET, height * 0.9)
	for i = 0, 2 do
		after(i * 0.22, function()
			Bursts.at("blast", position + V3(0, 1 + i, 0), VIOLET, height * 0.28, 4, V3(0, 1, 0))
			Bursts.at("embers", position + V3(0, 1, 0), VIOLET, 1.2, 9)
		end)
	end
end

-- The gate spits out something huge.
function MonsterMoments.bossEntrance(position: Vector3, color: Color3, final: boolean)
	Bursts.at("ring", position + LIFT, color, if final then 22 else 14)
	Bursts.at("dust", position, nil, 3.4, 16)
	Bursts.at("blast", position + V3(0, 5, 0), color, if final then 6 else 4, 6)
	Bursts.at("embers", position + V3(0, 4, 0), color, 2, 24)
	Fx.cracks(position, if final then 14 else 9, color, 3, 0, 8)
	Fx.light(position + V3(0, 6, 0), color, 50, 6, 1.2)
	Shake.add(if final then 1 else 0.7, 1.2)
end

-- The foot of something huge comes down.
function MonsterMoments.footstep(position: Vector3, final: boolean)
	Bursts.at("dust", position, nil, if final then 1.8 else 1.1, if final then 6 else 4)
	Shake.add(if final then 0.24 else 0.12, 0.22)
end

-- Red circle that fills up under a boss that is about to slam: the edge is the line you run for, a second ring
-- runs toward it and touches it when the blow lands. getPosition returns nil when the boss is gone.
function MonsterMoments.windup(getPosition: () -> Vector3?, radius: number, seconds: number)
	local edge = GroundRing.create("Danger", BLOOD, 2.6)
	local fill = GroundRing.create("DangerFill", C(255, 120, 80), 2)
	edge.Parent, fill.Parent = Effects.folder(), Effects.folder()
	Effects.animate(seconds, function(a)
		local at = getPosition()
		if not at or a >= 1 then
			edge:Destroy()
			fill:Destroy()
			return false
		end
		GroundRing.place(edge, V3(at.X, 0.5, at.Z), radius * math.min(a * 8, 1))
		GroundRing.place(fill, V3(at.X, 0.55, at.Z), math.max(radius * a, 0.5))
		return true
	end)
	-- the ground itself heats up
	Effects.emit(0, seconds, "Plate", BLOOD, nil, function(p, a)
		local at = getPosition()
		p.Size = V3(radius * 2.6, 0.05, radius * 2.6)
		p.Decal.Texture = "rbxasset://textures/particles/explosion01_implosion_main.dds"
		p.Decal.Color3 = BLOOD
		p.Decal.Transparency = if at then 0.75 - 0.5 * a else 1
		if at then
			p.CFrame = CF(at.X, 0.45, at.Z)
		end
	end)
end

function MonsterMoments.slam(position: Vector3, radius: number, color: Color3)
	Shake.add(1.05, 0.7)
	ScreenFlash.show(C(255, 200, 180), 0.45, 0.2)
	Bursts.at("ring", position + LIFT, color, radius)
	Bursts.at("ring", position + LIFT, C(255, 220, 190), radius * 0.6)
	Bursts.at("dust", position, nil, 3.2, 16)
	Bursts.at("sparks", position, color, 2, 16)
	Fx.debris(position, STONE, 10, 1.4, 26, 0.9)
	Fx.cracks(position, radius * 0.9, color, 1.8, 0, 9)
	Fx.scar(position, radius * 0.6, C(8, 7, 9), 5)
	for i = 1, Effects.count(8) do
		local out = Fx.flat(i * math.pi / 4)
		Fx.spike(position + out * radius * 0.55, 4, 2, STONE, Slate, 0.5, 0.03, out)
	end
end

return MonsterMoments
