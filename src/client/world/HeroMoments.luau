-- What happens to a hero besides attacking: placed, upgraded, evolved, possessed, stunned, overdriven.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local HeroMoments = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local after = Effects.after
local LIFT = V3(0, 0.5, 0)
local GOLD, FIRE, CRYSTAL = C(255, 196, 84), C(255, 120, 35), C(80, 200, 255)
local STONE = C(74, 66, 66)
local IRON, CURSE = C(52, 50, 62), C(170, 90, 255)

-- Lands from the sky; `land` is when the model touches the ground.
function HeroMoments.place(position: Vector3, color: Color3, land: number)
	after(land, function()
		Bursts.at("ring", position + LIFT, color, 6)
		Bursts.at("dust", position, nil, 1.3, 9)
		Bursts.at("sparks", position, color, 1, 8)
		Fx.debris(position, STONE, 3, 0.6, 13, 0.5)
		Shake.add(0.16)
	end)
end

function HeroMoments.levelUp(position: Vector3, color: Color3, height: number)
	Bursts.at("rune", position + LIFT, GOLD, 5)
	Fx.pillar(position, GOLD, height * 1.8, 2.4, 0.45)
	Bursts.at("embers", position + V3(0, height * 0.4, 0), color, 1.2, 14)
	after(0.18, function()
		Bursts.at("ring", position + LIFT, color, 7)
		Bursts.at("glow", position + V3(0, height * 0.5, 0), GOLD, height * 1.6)
		Bursts.at("sparks", position + V3(0, height * 0.4, 0), GOLD, 1.1, 12)
		Shake.add(0.2)
	end)
end

-- The Champion: `land` is the moment the giant comes down.
function HeroMoments.evolve(position: Vector3, color: Color3, height: number, land: number)
	Bursts.at("rune", position + LIFT, color, 9)
	Fx.pillar(position, GOLD, height * 4, height * 0.7, land * 1.25)
	Fx.pillar(position, Color3.new(1, 1, 1), height * 4, height * 0.3, land)
	Shake.add(0.35, land)
	for i = 1, Effects.count(6) do
		after(i * land / 7, function()
			local start = position + Fx.flat(i * 1.3) * height * 0.9
			Bursts.at("embers", start + V3(0, i * 0.9, 0), if i % 2 == 0 then GOLD else color, 1.5, 9)
		end)
	end
	Fx.light(position + V3(0, height, 0), color, 40, 5, land * 1.4)
	after(land, function()
		ScreenFlash.show(color, 0.8, 0.35)
		Shake.add(0.95)
		Bursts.at("ring", position + LIFT, GOLD, 17)
		Bursts.at("blast", position + V3(0, 2, 0), color, 6, 7)
		Bursts.at("dust", position, nil, 2.6, 14)
		Bursts.at("sparks", position + V3(0, 2, 0), GOLD, 2.2, 26)
		Bursts.at("embers", position + V3(0, height * 0.5, 0), color, 2, 24)
		Fx.debris(position, STONE, 9, 1.1, 24, 0.8)
		Fx.cracks(position, 11, color, 2, 0, 8)
		Fx.scar(position, 7, C(8, 7, 9), 5)
	end)
	after(land + 0.12, function()
		Bursts.at("ring", position + LIFT, color, 11)
	end)
end

-- A player steps into the hero.
function HeroMoments.possess(position: Vector3, height: number, mine: boolean)
	Fx.pillar(position, CRYSTAL, height * 3.4, 3.4, 0.6)
	Bursts.at("rune", position + LIFT, CRYSTAL, 8)
	Bursts.at("ring", position + LIFT, CRYSTAL, 12)
	Bursts.at("blast", position + V3(0, height * 0.4, 0), CRYSTAL, 3.4)
	Bursts.at("stars", position + V3(0, height * 0.6, 0), C(210, 245, 255), 2.2, 9)
	Bursts.at("embers", position + V3(0, 2, 0), CRYSTAL, 1.6, 20)
	Fx.light(position + V3(0, 4, 0), CRYSTAL, 34, 6, 0.6)
	if mine then
		ScreenFlash.show(CRYSTAL, 0.75, 0.35)
		Shake.add(0.5)
	end
end

function HeroMoments.release(position: Vector3)
	Bursts.at("ring", position + LIFT, CRYSTAL, 6)
	Bursts.at("embers", position + V3(0, 3, 0), CRYSTAL, 1.2, 12)
end

-- Foot dust of a hero that runs around.
function HeroMoments.step(position: Vector3)
	Bursts.at("dust", position, nil, 0.9, 3)
end

-- Two bands of iron chain with a violet glow, for as long as the hero is stunned.
function HeroMoments.chains(getFrame: () -> CFrame?, height: number, seconds: number)
	local bands = if Effects.isSlow() then 1 else 2
	local links = if Effects.isSlow() then 4 else 6
	local radius = height * 0.33
	local function link(band, tilt, i)
		local bright = i % 3 == 0
		local material = if bright then Enum.Material.Neon else Enum.Material.Metal
		Effects.emit(0.05, seconds, "Block", if bright then CURSE else IRON, material, function(p, a)
			local frame = getFrame()
			if not frame then
				p.Transparency = 1
				return
			end
			local t = a * seconds
			local tighten = 1 + 0.8 * math.max(0, 1 - t * 6)
			local open = math.max(0, (t - seconds + 0.15) / 0.15)
			p.Transparency = open
			p.Size = V3(radius * 1.25, 0.42, 0.3)
			p.CFrame = CF(frame.Position + V3(0, height * (0.24 + band * 0.18), 0))
				* tilt
				* ANG(0, i / links * math.pi * 2 + t * 0.5, 0)
				* CF(0, 0, radius * (tighten + open))
		end)
	end
	for band = 1, bands do
		local tilt = ANG(0.35 * (if band == 1 then 1 else -1), 0, 0.3)
		for i = 1, links do
			link(band, tilt, i)
		end
	end
	local start = getFrame()
	if start then
		Bursts.at("sparks", start.Position + V3(0, height * 0.5, 0), CURSE, 1, 8)
	end
	after(seconds, function()
		local frame = getFrame()
		if frame then
			Bursts.at("shards", frame.Position + V3(0, height * 0.5, 0), C(120, 112, 134), 0.7, 7)
		end
	end)
end

-- The war cry reaches one hero.
function HeroMoments.overdrive(position: Vector3, height: number)
	Bursts.at("ring", position + LIFT, FIRE, 6)
	Bursts.at("fireball", position + V3(0, height * 0.4, 0), nil, 2.6, 4, V3(0, 1, 0))
	Bursts.at("embers", position + V3(0, 2, 0), FIRE, 1.3, 10)
end

return HeroMoments
