-- The special attacks: the moments a player waits forty seconds for.
-- play(id, ctx) takes the same ctx as HeroAttacks and returns the seconds until impact and the extra per target.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local HeroMotion = require(script.Parent.HeroMotion)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local HeroSpecials = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local Mat = Enum.Material
local after = Effects.after
local LIFT = V3(0, 0.5, 0)

local FIRE, HOT, TEAL = C(255, 120, 35), C(255, 214, 130), C(60, 220, 230)
local GOLD, STORM, THORN = C(255, 195, 50), C(140, 190, 255), C(120, 230, 80)

local specials = {}

local function warning(ground, radius, color, seconds)
	Bursts.at("rune", ground + LIFT, color, radius)
	Effects.emit(0, seconds, "Plate", color, nil, function(p, a)
		local d = radius * (0.8 + 1.8 * a)
		p.Size = V3(d, 0.05, d)
		p.CFrame = CF(ground + V3(0, 0.5, 0))
		p.Decal.Texture = "rbxasset://textures/particles/explosion01_implosion_main.dds"
		p.Decal.Color3 = color
		p.Decal.Transparency = 0.5 - 0.4 * a
	end)
end

-- Meteor: a burning rock as big as a house comes in at an angle.
function specials.GiantLoaf(ctx)
	local ground = ctx.targets[1].foot * V3(1, 0, 1)
	local fall, size = 0.62, 8 + ctx.form
	local from = ground + V3(-26, 62, -22)
	warning(ground, 11, FIRE, fall)
	Effects.emit(0, fall, "Egg", C(255, 120, 50), Mat.CrackedLava, function(p, a)
		p.Size = V3(size * 1.25, size * 0.85, size)
		p.CFrame = CF(from:Lerp(ground + V3(0, 2, 0), a * a * 0.6 + a * 0.4)) * ANG(a * 5, a * 2, 0)
		p.Transparency = 0
	end)
	local lastPuff = 0
	Effects.animate(fall, function(a)
		if a - lastPuff > 0.07 then
			lastPuff = a
			local at = from:Lerp(ground + V3(0, 2, 0), a * a * 0.6 + a * 0.4)
			Bursts.at("fireball", at, nil, 5.5, 3)
			Bursts.at("smoke", at, nil, 3.4, 2)
		end
		return true
	end)
	after(fall, function()
		ScreenFlash.show(C(255, 214, 170), 0.9, 0.3)
		Shake.add(1.1)
		Fx.explosion(ground + V3(0, 3, 0), 13, nil, false)
		Bursts.at("fireball", ground + V3(0, 6, 0), nil, 9, 8)
		Bursts.at("ring", ground + LIFT, HOT, 19)
		Bursts.at("dust", ground, nil, 3.4, 14)
		Bursts.at("embers", ground + V3(0, 3, 0), FIRE, 2, 24)
		Fx.debris(ground, C(70, 36, 26), 12, 1.5, 30, 1, 0, Mat.CrackedLava)
		Fx.cracks(ground, 13, FIRE, 2.2, 0, 8)
		Fx.burnt(ground, 11, 6, 0, FIRE)
	end)
	after(fall + 0.14, function()
		Bursts.at("ring", ground + LIFT, FIRE, 13)
	end)
	return fall, 0.01
end

-- The kraken: tentacles break through the road, curl over the monsters and slam.
function specials.BigCatch(ctx)
	local color = C(28, 60, 74)
	local most = if Effects.isSlow() then 3 else 7
	Bursts.at("rune", ctx.base + LIFT, TEAL, 7)
	Bursts.at("ring", ctx.base + LIFT, TEAL, ctx.reach or 22)
	Shake.add(0.45, 0.9)
	for i, target in ctx.targets do
		if i > most then
			break
		end
		local foot = target.foot * V3(1, 0, 1)
		local away = Fx.flat(i * 2.4) * 4.5
		local delay = (i - 1) * 0.05
		local big = if target.boss then 1.7 else 1
		Fx.tentacle(foot + away, foot, 11 * big, 2 * big, color, TEAL, 1.15, delay)
		after(delay, function()
			Bursts.at("splash", foot + away, TEAL, 2.2, 10)
			Bursts.at("dust", foot + away, nil, 1.6, 6)
			Fx.scar(foot + away, 3.4, C(6, 22, 28), 2.4)
		end)
		after(delay + 0.55, function()
			Bursts.at("splash", foot, TEAL, 2.2, 12)
			Bursts.at("ring", foot + LIFT, TEAL, 6)
			Bursts.at("sparks", foot + V3(0, 1, 0), TEAL, 1.6, 8)
			if i <= 2 then
				Shake.add(0.45)
			end
		end)
	end
	after(0.5, function()
		ScreenFlash.show(C(170, 245, 255), 0.4)
	end)
	return 0.55, 0.05
end

-- Five seconds of darkness and gold around the hero.
function specials.QueensSwarm(ctx)
	local radius, seconds = (ctx.reach or 17) * 0.9, 4.6
	local centre = ctx.base + V3(0, 3.5, 0)
	Bursts.at("rune", ctx.base + LIFT, GOLD, 8)
	Bursts.at("ring", ctx.base + LIFT, GOLD, radius)
	Shake.add(0.3, 0.6)
	-- the leaders of the swarm draw golden trails
	for i = 1, Effects.count(12) do
		local orbit, phase, height = Fx.rand(0.35, 1) * radius, math.random() * 6, Fx.rand(-1.5, 3)
		local turn = Fx.rand(2.6, 4.4) * (if i % 2 == 0 then 1 else -1)
		local ready = false
		Effects.emit(i * 0.03, seconds, "Streak", C(20, 15, 12), Mat.SmoothPlastic, function(p, a)
			if not ready then
				ready = true
				p.Size = V3(0.45, 0.45, 0.45)
				p.Top.Position, p.Bottom.Position = V3(0, 0.3, 0), V3(0, -0.3, 0)
				p.Trail.Color = ColorSequence.new(GOLD, C(120, 60, 10))
				p.Trail.Lifetime = 0.32
			end
			local t = a * seconds
			local angle = phase + turn * t
			local spread = orbit * math.min(t * 2.5, 1) * math.min((1 - a) * 8, 1)
			p.CFrame = CF(centre + Fx.flat(angle) * spread + V3(0, height + math.sin(t * 6 + phase) * 1.4, 0))
		end)
	end
	local waited = 0
	Effects.animate(seconds, function(a)
		if a * seconds - waited > 0.13 then
			waited = a * seconds
			for _ = 1, Effects.count(3) do
				local angle = math.random() * 6.28
				local spot = centre + Fx.flat(angle) * Fx.rand(0.25, 1) * radius + V3(0, Fx.rand(-2, 1), 0)
				local along = spot + Fx.flat(angle + 1.7) * 7
				Bursts.throw("hornets", spot, along, 0.4, nil, 1.7, 9)
				Bursts.throw("swarm", spot, along, 0.4, GOLD, 1, 4)
			end
		end
		return true
	end)
	return 0.25, 0.03
end

-- An anvil, still glowing from the forge, straight out of the sky.
function specials.AnvilDrop(ctx)
	local fall = 0.42
	for i, target in ctx.targets do
		if i > 2 then
			break
		end
		local ground = target.foot * V3(1, 0, 1)
		local delay = (i - 1) * 0.16
		local size = if target.boss then 1.7 else 1.35
		local turn = ANG(0, 0.6 + i, 0)
		local stay = 0.9
		after(delay, function()
			warning(ground, 6 * size, FIRE, fall)
		end)
		for _, piece in
			{
				{ V3(0, 0.7, 0), V3(5, 1.4, 4), C(46, 44, 54), Mat.Metal },
				{ V3(0, 2.3, 0), V3(2.6, 2, 2.4), C(38, 36, 46), Mat.Metal },
				{ V3(0, 4.3, 0), V3(8, 2.2, 3.4), C(58, 56, 68), Mat.Metal },
				{ V3(4.6, 4.5, 0), V3(2.4, 1.3, 2), C(58, 56, 68), Mat.Metal },
				{ V3(0, 3.3, 0), V3(8.1, 0.28, 3.5), C(255, 110, 30), Mat.Neon },
				{ V3(0, 0.1, 0), V3(5.4, 0.3, 4.4), C(255, 140, 50), Mat.Neon },
			}
		do
			Effects.emit(delay, fall + stay, "Block", piece[3], piece[4], function(p, a)
				local t = a * (fall + stay)
				local drop = math.min(t / fall, 1)
				local sink = math.max(0, (t - fall - stay + 0.3) / 0.3)
				p.Size = piece[2] * size
				p.CFrame = CF(ground + V3(0, 58 * (1 - drop * drop) - sink * 9, 0))
					* turn
					* CF(piece[1] * size)
				p.Transparency = 0
			end)
		end
		after(delay + fall, function()
			ScreenFlash.show(C(255, 230, 190), 0.8)
			Shake.add(1)
			Bursts.at("ring", ground + LIFT, HOT, 14 * size)
			Bursts.at("dust", ground, nil, 2.6 * size, 12)
			Bursts.at("sparks", ground + V3(0, 1.5, 0), HOT, 2.4 * size, 26)
			Bursts.at("glow", ground + V3(0, 3, 0), FIRE, 16)
			Fx.light(ground + V3(0, 4, 0), FIRE, 34, 6, 0.45)
			Fx.cracks(ground, 11 * size, FIRE, 2.4, 0, 7)
			Fx.burnt(ground, 7 * size, 5, 0, FIRE)
			Fx.debris(ground, C(70, 64, 70), 10, 1.2, 24, 0.8)
			for s = 1, Effects.count(6) do
				local out = Fx.flat(s * math.pi / 3)
				Fx.spike(ground + out * 5 * size, 3.4 * size, 1.7, C(54, 48, 54), Mat.Slate, 0.9, 0, out)
			end
		end)
	end
	return fall, 0.16
end

-- A wall of thorns around the whole range, and a cage over every monster.
function specials.BrambleWall(ctx)
	local radius = (ctx.reach or 18) * 0.85
	Bursts.at("ring", ctx.base + LIFT, THORN, radius)
	Bursts.at("rune", ctx.base + LIFT, THORN, 7)
	Shake.add(0.5, 1)
	for i, target in ctx.targets do
		if i > (if Effects.isSlow() then 4 else 8) then
			break
		end
		local foot = target.foot * V3(1, 0, 1)
		local size = math.clamp(target.height / 5, 0.9, 2.2)
		for r = 1, 3 do
			Fx.root(
				foot + Fx.flat(r * 2.1) * 1.8 * size,
				6 * size,
				0.8 * size,
				2.5,
				0.08 + i * 0.03,
				C(210, 60, 90)
			)
		end
		after(0.08 + i * 0.03, function()
			Bursts.at("dust", foot, C(86, 70, 50), 1.6, 6)
			Bursts.at("shards", foot, THORN, 1, 6)
			Fx.scar(foot, 3.6 * size, C(12, 20, 8), 3)
		end)
	end
	local n = Effects.count(14)
	for i = 1, n do
		Fx.root(ctx.base + Fx.flat(i / n * math.pi * 2) * radius, Fx.rand(5, 7.5), 1.1, 2.3, i * 0.02)
	end
	return 0.12, 0.03
end

-- Five guns at once: a ghostly battery opens up behind the captain.
function specials.Broadside(ctx)
	local ghost = C(90, 240, 170)
	local first = ctx.targets[1]
	local way = (first.foot - ctx.base) * V3(1, 0, 1)
	local facing = CFrame.lookAlong(ctx.base, if way.Magnitude > 0.1 then way else V3(0, 0, -1))
	for i = 1, 5 do
		local target = ctx.targets[(i - 1) % #ctx.targets + 1]
		local gun = (facing * CF((i - 3) * 3.6, 7.5 - math.abs(i - 3) * 0.8, 2)).Position
		local to = target.centre + Fx.randomFlat() * Fx.rand(0, 2)
		local aim = CFrame.lookAt(gun, to)
		local delay = 0.16 + (i - 1) * 0.12
		Effects.emit(0, delay + 0.5, "Cylinder", C(26, 30, 34), Mat.Metal, function(p, a)
			local t = a * (delay + 0.5)
			local kick = if t > delay then math.max(0, 1 - (t - delay) * 5) * 1.6 else 0
			local grow = math.min(t / 0.12, 1) * math.min((1 - a) * 6, 1)
			p.Size = V3(5, 1.7, 1.7) * math.max(grow, 0.05)
			p.CFrame = aim * CF(0, 0, kick) * ANG(0, math.pi / 2, 0)
			p.Transparency = 0
		end)
		Bursts.at("blast", gun, ghost, 1.6, 2)
		after(delay, function()
			Bursts.throw("muzzle", gun, gun + aim.LookVector * 9, 0.2, nil, 1.6)
			Bursts.at("smoke", gun + aim.LookVector * 3, C(150, 156, 160), 2.2, 4, aim.LookVector)
			Bursts.at("glow", gun + aim.LookVector * 3, HOT, 9)
			Shake.add(0.3, 0.2)
		end)
		Fx.shot(gun, to, 5, 2, C(24, 24, 30), Mat.Metal, ghost, 0.32, delay)
		after(delay + 0.32, function()
			Fx.explosion(to, 7.5, nil, true)
			Fx.debris(target.foot, C(66, 58, 54), 5, 1, 22, 0.7)
			Shake.add(0.5)
			if i == 1 then
				ScreenFlash.show(HOT, 0.45)
			end
		end)
	end
	return 0.48, 0.12
end

-- Black clouds, then lightning on twelve monsters.
function specials.Thunderstorm(ctx)
	Bursts.at("ring", ctx.base + LIFT, STORM, ctx.reach or 26)
	Bursts.at("rune", ctx.base + LIFT, STORM, 7)
	Fx.pillar(ctx.base, STORM, 26, 2.4, 0.5)
	for i, target in ctx.targets do
		if i > (if Effects.isSlow() then 6 else 12) then
			break
		end
		local foot = target.foot
		local cloud = foot + V3(Fx.rand(-2, 2), 24, Fx.rand(-2, 2))
		if i % 2 == 1 then
			Bursts.at("smoke", cloud, C(60, 58, 86), 5.5, 3, V3(0, -1, 0))
		end
		after(0.3 + (i - 1) * 0.07, function()
			Fx.bolt(cloud, target.centre, 0.9, C(190, 215, 255), 0.3)
			Bursts.at("glow", target.centre, STORM, 10)
			Bursts.at("ring", foot * V3(1, 0, 1) + LIFT, STORM, 5)
			Bursts.at("sparks", target.centre, C(220, 235, 255), 1.4, 9)
			Fx.scar(foot * V3(1, 0, 1), 2.6, C(6, 8, 16), 2.4)
			if i % 3 == 1 then
				Fx.light(foot + V3(0, 6, 0), STORM, 40, 7, 0.2)
				Shake.add(0.45, 0.25)
				ScreenFlash.show(C(205, 220, 255), 0.6, 0.18)
			end
		end)
	end
	return 0.3, 0.07
end

-- The dragon turns once around and sets the whole range on fire.
function specials.Inferno(ctx)
	local radius = ctx.reach or 24
	local mouth = ctx.base + V3(0, 9, 0) -- the dragon is in the air by then
	local seconds, turned = 0.85, -1
	Bursts.at("ring", ctx.base + LIFT, FIRE, radius)
	Shake.add(0.7, 1.2)
	ScreenFlash.show(C(255, 190, 130), 0.55, 0.35)
	local arms = if Effects.isSlow() then 1 else 3
	Effects.animate(seconds, function(a)
		local part = math.floor(a * 14)
		if part ~= turned then
			turned = part
			for arm = 1, arms do
				local direction = Fx.flat(a * 5.2 + arm / arms * math.pi * 2)
				Bursts.throw("breath", mouth, ctx.base + direction * radius + V3(0, 1, 0), 0.42, nil, 1.9, 7)
			end
		end
		return true
	end)
	Fx.light(mouth, FIRE, 50, 6, 1)
	for i, target in ctx.targets do
		if i > (if Effects.isSlow() then 3 else 8) then
			break
		end
		after(0.3 + i * 0.03, function()
			Bursts.at("fireball", target.centre, nil, 3.6, 4, V3(0, 1, 0))
			Bursts.at("embers", target.centre, FIRE, 1.4, 8)
			Fx.burnt(target.foot * V3(1, 0, 1), 3.6, 3.5, 0, FIRE)
		end)
	end
	after(0.5, function()
		Fx.scar(ctx.base, radius * 0.7, C(10, 6, 6), 4.5, 0, 0.55)
	end)
	return 0.3, 0.03
end

local CHARGE = {
	GiantLoaf = FIRE,
	BigCatch = TEAL,
	QueensSwarm = GOLD,
	AnvilDrop = FIRE,
	BrambleWall = THORN,
	Broadside = C(90, 240, 170),
	Thunderstorm = STORM,
	Inferno = FIRE,
}

function HeroSpecials.play(specialId: string, ctx): (number, number)
	local play = specials[specialId]
	if not play or #ctx.targets == 0 then
		return 0, 0
	end
	HeroMotion.special()
	local color = CHARGE[specialId]
	Bursts.at("glow", ctx.base + V3(0, 4, 0), color, 13)
	Bursts.at("stars", ctx.base + V3(0, 5, 0), color, 2.4)
	Bursts.at("embers", ctx.base + V3(0, 2, 0), color, 1.4, 12)
	Fx.pillar(ctx.base, color, 16, 2, 0.35)
	return play(ctx)
end

return HeroSpecials
