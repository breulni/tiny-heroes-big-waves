-- How monsters go down: flung away by a big hit, burnt to embers, or shattered in their glow colour. Bosses blow up.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local MonsterDeaths = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local after = Effects.after
local MAX_CORPSES = 9
local GRAVITY = 62
local GOLD, EMBER, DARK = C(255, 190, 70), C(255, 110, 36), C(20, 18, 24)
local LIFT = V3(0, 0.5, 0)

local corpses = {}
local count = 0

local function forget(model)
	if corpses[model] then
		corpses[model] = nil
		count -= 1
		model:Destroy()
	end
end

function MonsterDeaths.clear()
	for model in corpses do
		model:Destroy()
	end
	corpses, count = {}, 0
end

-- Without its texture a mesh can take any colour and material.
local function repaint(monster, color, material)
	for _, skin in monster.skins do
		skin.part.TextureID = ""
		skin.part.Color = color
		skin.part.Material = material
	end
end

local function fade(monster, transparency)
	for _, skin in monster.skins do
		skin.part.Transparency = transparency
	end
end

local function shatter(position, color, size)
	Bursts.at("glow", position, color, 2.4 * size)
	Bursts.at("shards", position, color, 0.75 * size, 9)
	Bursts.at("blast", position, color, 1.5 * size, 3)
	Bursts.at("embers", position, color, 0.9 * size, 6)
	Fx.debris(position, color:Lerp(DARK, 0.55), 3, 0.6 * size, 13, 0.5)
end

-- Flies away from the blow, spinning, and breaks where it lands.
local function launch(monster, start, away, power, size)
	local velocity = away * 15 * power + V3(0, 19 + 5 * power, 0)
	local spinX, spinY, spinZ = Fx.rand(4, 9), Fx.rand(-4, 4), Fx.rand(-5, 5)
	local middle = CF(0, monster.height / 2, 0)
	local back = middle:Inverse()
	local seconds = math.clamp((velocity.Y * 2) / GRAVITY, 0.4, 0.85)
	Effects.animate(seconds, function(a)
		local model = monster.model
		if not corpses[model] then
			return false
		end
		local t = a * seconds
		local offset = velocity * t + V3(0, -GRAVITY / 2 * t * t, 0)
		if a >= 1 then
			shatter(start.Position + V3(offset.X, 1, offset.Z), monster.color, size)
			forget(model)
			return false
		end
		model:PivotTo((start + offset) * middle * ANG(spinX * t, spinY * t, spinZ * t) * back)
		return true
	end)
	Bursts.at("sparks", start.Position + V3(0, 1.5, 0), monster.color, size, 7, velocity)
end

-- Turns to glowing coal, drops to its knees and drifts away as embers.
local function burn(monster, start, size)
	repaint(monster, C(255, 120, 50), Enum.Material.CrackedLava)
	local side = if monster.id % 2 == 0 then 1 else -1
	local puffs = 0
	Effects.animate(0.6, function(a)
		local model = monster.model
		if not corpses[model] then
			return false
		end
		if a >= 1 then
			forget(model)
			return false
		end
		local sink = CF(0, -a * a * monster.height * 0.35, 0)
		model:PivotTo(start * sink * ANG(a * a * 0.9, 0, side * a * 0.35))
		fade(monster, a * a)
		if a * 4 > puffs then
			puffs += 1
			local at = start.Position + V3(0, monster.height * (0.7 - a * 0.5), 0)
			Bursts.at("embers", at, EMBER, 1.1 * size, 7)
			Bursts.at("fireball", at, nil, 1.1 * size, 2, V3(0, 1, 0))
		end
		return true
	end)
	after(0.45, function()
		Bursts.at("smoke", start.Position + V3(0, 1, 0), nil, 1.2 * size, 2)
	end)
end

local COIN_TIME = 1.7
local function coinRain(from, n)
	for i = 1, Effects.count(n) do
		local velocity = Fx.randomFlat() * Fx.rand(4, 17) + V3(0, Fx.rand(26, 44), 0)
		local x, z = Fx.rand(4, 12), Fx.rand(4, 12)
		-- when it hits the ground, so it stays lying there
		local landing = (velocity.Y + math.sqrt(velocity.Y ^ 2 + 128 * from.Y)) / 64
		Effects.emit(i * 0.018, COIN_TIME, "Cylinder", GOLD, Enum.Material.Metal, function(p, a)
			local t = a * COIN_TIME
			local down = t >= landing
			local reach = math.min(t, landing)
			local y = math.max(from.Y + velocity.Y * reach - 32 * reach * reach, 0.6)
			p.Size = V3(0.28, 1.35, 1.35) * (1 - math.max(0, a - 0.85) / 0.15)
			p.CFrame = CF(from.X + velocity.X * reach, y, from.Z + velocity.Z * reach)
				* (if down then ANG(0, 0, math.pi / 2) else ANG(x * t, 0, z * t))
			p.Transparency = 0
		end)
	end
end

local function bossBlast(ground, middle, color, size, final)
	ScreenFlash.show(color, 0.7, 0.35)
	Shake.add(1.3, 0.9)
	Bursts.at("fireball", middle, nil, 3.6 * size, 7)
	Bursts.at("blast", middle, color, 3.6 * size, 6)
	Bursts.at("ring", ground + LIFT, GOLD, 20 * size)
	Bursts.at("smoke", middle, nil, 4.5 * size, 7)
	Bursts.at("dust", ground, nil, 3.4 * size, 16)
	Bursts.at("embers", middle, color, 2.6, 34)
	Bursts.at("shards", middle, color, 1.8 * size, 22)
	Fx.debris(middle, color:Lerp(DARK, 0.6), 12, 1.6 * size, 28, 1.1)
	Fx.light(middle, color, 60, 8, 0.7)
	Fx.pillar(ground, color, 60, 5 * size, 0.7)
	Fx.burnt(ground, 11 * size, 7, 0, color)
	coinRain(middle, if final then 34 else 18)
	after(0.16, function()
		Bursts.at("ring", ground + LIFT, color, 17 * size)
	end)
end

-- Cracks open, sinks to its knees and explodes in its own colour.
local function bossDeath(monster, start)
	local final = monster.def.boss == "final"
	local size = if final then 1.5 else 1
	local color, height = monster.color, monster.height
	local ground = start.Position
	local middle = ground + V3(0, height * 0.5, 0)
	local time = if final then 1.25 else 0.8
	Effects.slowMotion(if final then 0.9 else 0.4)
	ScreenFlash.show(color, 0.7, 0.3)
	Shake.add(0.7, 0.8)
	Bursts.at("ring", ground + LIFT, color, 13 * size)
	Bursts.at("glow", middle, color, height * 1.2)
	Fx.cracks(ground, 12 * size, color, 2.2, 0, 8)
	local bursts = 0
	Effects.animate(time, function(a)
		local model = monster.model
		if not corpses[model] then
			return false
		end
		if a >= 1 then
			forget(model)
			bossBlast(ground, middle, color, size, final)
			return false
		end
		local shake = math.sin(a * 90) * 0.35 * a
		model:PivotTo(start * CF(shake, -height * 0.16 * a * a, 0) * ANG(0.28 * a * a, 0, shake * 0.06))
		if a * 6 > bursts then
			bursts += 1
			if bursts == 4 then
				repaint(monster, color, Enum.Material.CrackedLava)
			end
			local out = V3(Fx.rand(-1, 1), Fx.rand(-0.8, 1), Fx.rand(-1, 1)) * height * 0.3
			Bursts.at("blast", middle + out, color, 2.4 * size, 4)
			Bursts.at("sparks", middle + out, color, 1.6 * size, 10)
			Bursts.at("glow", middle + out, color, 4 * size)
			Shake.add(0.25 + a * 0.3, 0.25)
		end
		return true
	end)
	return time
end

-- how: { from = where the blow came from, power = 0 to 2, fire = it was burning }.
-- Takes over the model and destroys it. Returns the seconds until the final blast of a boss.
function MonsterDeaths.play(monster, how): number
	local model = monster.model
	local start = model:GetPivot()
	local boss = monster.def.boss
	local size = math.sqrt(monster.def.size)
	local middle = start.Position + V3(0, monster.height / 2, 0)
	if not boss and count >= (if Effects.isSlow() then 3 else MAX_CORPSES) then
		shatter(middle, monster.color, size)
		model:Destroy()
		return 0
	end
	corpses[model] = true
	count += 1
	if boss then
		return bossDeath(monster, start)
	elseif how.fire then
		burn(monster, start, size)
	elseif (how.power or 0) >= 0.5 then
		local away = if how.from then (start.Position - how.from) * V3(1, 0, 1) else Vector3.zero
		launch(monster, start, if away.Magnitude > 0.5 then away.Unit else Fx.randomFlat(), how.power, size)
	else
		-- a jolt in its own colour, then it is gone
		repaint(monster, monster.color, Enum.Material.SmoothPlastic)
		after(0.05, function()
			if corpses[model] then
				shatter(middle, monster.color, size)
				forget(model)
			end
		end)
	end
	return 0
end

return MonsterDeaths
