-- The normal attack of every hero: what leaves the weapon and what it does to the target.
-- play(ctx) returns the seconds until the first target is hit, and the extra seconds per following target.
--
-- ctx: from = muzzle, base = the hero's feet, targets = list of { foot, centre, height, boss }, form, champion,
--      scale (grows with the form), wind = seconds until the arm releases, pace = 1 or less when attacks follow
--      each other faster than the move takes, radius = splash, reach = range, finisher = last move of a combo.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local HeroMotion = require(script.Parent.HeroMotion)
local Shake = require(script.Parent.Shake)

local HeroAttacks = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local Mat = Enum.Material
local after = Effects.after

local FIRE, HOT = C(255, 130, 40), C(255, 210, 120)
local TEAL, GOLD = C(60, 220, 230), C(255, 190, 50)
local STORM, THORN = C(120, 200, 255), C(120, 230, 80)
local STEEL = C(120, 126, 142)

local attacks = {}

-- A loaf of molten stone: high arc, fire trail, blows up a whole crowd.
function attacks.BakerBram(ctx)
	local target, s = ctx.targets[1], ctx.scale
	local flight = 0.32 * ctx.pace
	Fx.shot(
		ctx.from,
		target.centre,
		7 + s * 2,
		1.5 * s,
		C(255, 120, 40),
		Mat.CrackedLava,
		FIRE,
		flight,
		ctx.wind
	)
	after(ctx.wind, function()
		Bursts.at("sparks", ctx.from, FIRE, 0.8 * s, 5)
	end)
	after(ctx.wind + flight, function()
		Fx.explosion(target.centre, (ctx.radius or 7) * 0.72, nil, ctx.form >= 3)
		Bursts.at("embers", target.centre, FIRE, s)
		Fx.debris(target.centre, C(60, 34, 26), 3 + ctx.form, 0.6 * s, 15, 0.55, 0, Mat.CrackedLava)
		if ctx.champion then
			Bursts.at("fireball", target.foot + V3(0, 5, 0), nil, 5)
			Shake.add(0.2)
		end
	end)
	return ctx.wind + flight, 0.01
end

-- A harpoon on a chain: shoots out, bites, and yanks the monster back.
function attacks.FisherFinn(ctx)
	local s = ctx.scale
	local out, back = 0.11 * ctx.pace, 0.24 * ctx.pace
	local total = out + back
	for _, target in ctx.targets do
		local from, to = ctx.from, target.centre
		local home = from:Lerp(to, 0.45) + V3(0, 1.5, 0)
		local function tip(a)
			local t = a * total
			return if t < out then from:Lerp(to, t / out) else to:Lerp(home, ((t - out) / back) ^ 2)
		end
		Fx.chain(total, 0.34 * s, C(70, 80, 96), TEAL, ctx.wind, function(a)
			return from, tip(a)
		end)
		Effects.emit(ctx.wind, total, "Wedge", STEEL, Mat.Metal, function(p, a)
			p.Size = V3(0.3, 0.8, 1.7) * s
			p.CFrame = CFrame.lookAt(tip(a), to + (to - from).Unit) * CFrame.Angles(0, math.pi, 0)
			p.Transparency = 0
		end)
		after(ctx.wind + out, function()
			Bursts.at("splash", to, TEAL, 0.9 * s, nil, from - to)
			Bursts.at("sparks", to, TEAL, 0.9 * s, 7, from - to)
			Bursts.at("glow", to, TEAL, 4.5 * s)
			if ctx.champion then
				Bursts.at("ring", target.foot + V3(0, 0.5, 0), TEAL, 5)
			end
		end)
	end
	return ctx.wind + out, 0.02
end

-- Black and gold: a stream of hornets that swallows the target.
function attacks.BeeKeeperBea(ctx)
	local s = ctx.scale
	local flight = 0.24 * ctx.pace
	for i, target in ctx.targets do
		if i > (if Effects.isSlow() then 2 else 5) then
			break
		end
		local to = target.centre
		after(ctx.wind, function()
			Bursts.throw("hornets", ctx.from, to, flight, nil, 1 + 0.25 * s)
			Bursts.throw("swarm", ctx.from, to, flight, GOLD, 0.9 + 0.35 * s)
		end)
		after(ctx.wind + flight, function()
			Bursts.at("hornets", to, nil, 1.3)
			Bursts.at("sparks", to, GOLD, 0.7 * s, 5)
			if ctx.champion then
				Bursts.at("blast", to, C(150, 210, 60), 1.6, 3)
			end
		end)
	end
	return ctx.wind + flight, 0.02
end

-- Hammer on the ground: the shock runs to the target and the road breaks open under it.
function attacks.BlacksmithBerta(ctx)
	local s = ctx.scale
	local travel = 0.07 * ctx.pace
	for index, target in ctx.targets do
		local foot = target.foot
		local way = (foot - ctx.base) * V3(1, 0, 1)
		local side = if way.Magnitude > 0.1 then way.Unit else V3(0, 0, -1)
		for i = 1, if ctx.champion then 3 else 2 do
			local spot = ctx.base:Lerp(foot, 0.25 + i * 0.22)
			Fx.spike(
				spot,
				(0.9 + i * 0.3) * s,
				0.9 * s,
				C(62, 54, 58),
				Mat.Slate,
				0.12,
				ctx.wind + travel * i / 3,
				side
			)
		end
		after(ctx.wind + travel, function()
			Bursts.at("ring", foot + V3(0, 0.5, 0), FIRE, 3.2 * s)
			Bursts.at("sparks", foot + V3(0, 1, 0), HOT, 1.1 * s, 12)
			Bursts.at("glow", foot + V3(0, 1.4, 0), FIRE, 5.5 * s)
			Bursts.at("dust", foot, nil, 0.9 * s, 4)
			if index == 1 and (ctx.finisher or ctx.form >= 3) then
				Fx.cracks(
					foot,
					(if ctx.finisher then 5 else 3.4) * s,
					FIRE,
					if ctx.finisher then 1 else 0.7,
					0,
					4
				)
			end
			if ctx.champion then
				Shake.add(0.14, 0.18)
			end
		end)
		Fx.debris(foot, C(74, 64, 66), 2, 0.55 * s, 13, 0.45, ctx.wind + travel)
	end
	after(ctx.wind, function()
		-- where the hammer itself comes down
		local spot = V3(ctx.from.X, ctx.base.Y, ctx.from.Z)
		Bursts.at("sparks", spot + V3(0, 1, 0), HOT, 0.9 * s, 6)
		if ctx.finisher then
			Bursts.at("ring", spot + V3(0, 0.5, 0), HOT, 5 * s)
			Bursts.at("dust", spot, nil, 1.5 * s, 7)
			Fx.debris(spot, C(74, 64, 66), 4, 0.7 * s, 17, 0.55)
		end
	end)
	return ctx.wind + travel, 0.03
end

-- Thorned roots burst out of the road around the feet.
function attacks.GardenerGwen(ctx)
	local s = ctx.scale
	local tip = if ctx.champion then C(230, 60, 90) else nil
	for i, target in ctx.targets do
		local delay = ctx.wind + (i - 1) * 0.04
		for r = 1, if i <= 3 then 3 else 2 do
			local offset = Fx.flat(r * 2.1 + i) * (1 + 0.35 * s)
			Fx.root(
				target.foot + offset,
				Fx.rand(3, 4.4) * (0.75 + 0.3 * s),
				0.55 * s,
				0.45,
				delay + r * 0.02,
				tip
			)
		end
		after(delay, function()
			Bursts.at("dust", target.foot, C(86, 70, 50), 0.9 * s, 5)
			Bursts.at("shards", target.foot + V3(0, 1, 0), THORN, 0.6 * s, 6)
			Bursts.at("ring", target.foot + V3(0, 0.5, 0), THORN, 2.6 * s)
			if ctx.champion then
				Bursts.at("embers", target.centre, C(255, 90, 120), 1.2, 6)
			end
		end)
	end
	return ctx.wind, 0.04
end

-- A siege cannon: fire and smoke out of the barrel, a black ball, a real explosion.
function attacks.PiratePip(ctx)
	local target, s = ctx.targets[1], ctx.scale
	local flight = math.clamp((target.centre - ctx.from).Magnitude / 130, 0.12, 0.34) * ctx.pace
	local green = C(90, 240, 170)
	after(ctx.wind, function()
		local way = target.centre - ctx.from
		Bursts.throw("muzzle", ctx.from, ctx.from + way.Unit * 6 * s, 0.18, nil, 0.9 * s)
		Bursts.at("glow", ctx.from, HOT, 7 * s)
		Bursts.at("smoke", ctx.from, C(150, 150, 160), 1.3 * s, 5, way)
		Bursts.at("sparks", ctx.from, HOT, s, 6, way)
		Fx.light(ctx.from, HOT, 16, 4, 0.16)
	end)
	Fx.shot(
		ctx.from,
		target.centre,
		2.5,
		1.35 * s,
		C(24, 24, 30),
		Mat.Metal,
		if ctx.champion then green else HOT,
		flight,
		ctx.wind
	)
	after(ctx.wind + flight, function()
		Fx.explosion(target.centre, (ctx.radius or 4.5) * 1.05, nil, true)
		Fx.debris(target.foot, C(66, 58, 54), 5, 0.75 * s, 18, 0.6)
		if ctx.champion then
			Bursts.at("blast", target.centre, green, 4)
		end
		Shake.add(0.1 + 0.05 * ctx.form)
	end)
	return ctx.wind + flight, 0.01
end

-- Lightning that leaps from one monster to the next.
function attacks.WizardWisp(ctx)
	local s = ctx.scale
	local color = if ctx.champion then C(190, 160, 255) else STORM
	local leap = 0.045 * ctx.pace
	local previous = ctx.from
	Bursts.at("glow", ctx.from, color, 4 * s)
	for i, target in ctx.targets do
		if i > (if Effects.isSlow() then 3 else 8) then
			break
		end
		local to, delay = target.centre, ctx.wind + (i - 1) * leap
		local start = previous
		-- drawn when it happens, so the branches do not wait in the queue
		after(delay, function()
			Fx.bolt(start, to, 0.42 * s, color, 0.2)
			if ctx.form >= 3 and i <= 3 then
				Fx.bolt(to, to + Fx.randomFlat() * 4 + V3(0, 2, 0), 0.2 * s, color, 0.16)
			end
			Bursts.at("glow", to, color, 4.6 * s)
			Bursts.at("sparks", to, C(220, 240, 255), 0.8 * s, 6)
		end)
		if i == 1 then
			Fx.light(to, color, 18, 4, 0.18, delay)
		end
		previous = to
	end
	return ctx.wind, leap
end

-- A cone of fire that rolls over everything in front of the dragon.
function attacks.DragonPupDodo(ctx)
	local s = ctx.scale
	local aim = ctx.targets[1].centre - ctx.from
	local reach = 6
	for _, target in ctx.targets do
		reach = math.max(reach, (target.centre - ctx.from).Magnitude + 2)
	end
	local to = ctx.from + (if aim.Magnitude > 0.1 then aim.Unit else V3(0, 0, -1)) * reach
	local tint = if ctx.champion then C(255, 214, 235) else nil
	for pulse = 0, if ctx.form >= 3 then 2 else 1 do
		after(ctx.wind + pulse * 0.07 * ctx.pace, function()
			Bursts.throw("breath", ctx.from, to, 0.34 * ctx.pace + 0.06, tint, 0.75 + 0.4 * s)
		end)
	end
	after(ctx.wind, function()
		Bursts.throw("swarm", ctx.from, to, 0.36, HOT, 0.8 * s, 6)
		Bursts.at("glow", ctx.from, FIRE, 4 * s)
		if ctx.form >= 2 then
			Fx.light(ctx.from:Lerp(to, 0.6), FIRE, 20, 3, 0.25)
		end
	end)
	after(ctx.wind + 0.2 * ctx.pace, function()
		Bursts.at("embers", to, FIRE, s, 6)
		if ctx.champion then
			Fx.scar(V3(to.X, ctx.base.Y, to.Z), 5, C(10, 6, 6), 1.6, 0, 0.6)
		end
	end)
	return ctx.wind + 0.14 * ctx.pace, 0.02
end

function HeroAttacks.play(heroId: string, ctx): (number, number)
	local play = attacks[heroId]
	if not play or #ctx.targets == 0 then
		return 0, 0
	end
	-- the last blow of a combo looks heavier; what it does was decided by the server
	local actor = HeroMotion.actor
	ctx.finisher = actor ~= nil and actor.finisher == true
	if ctx.finisher then
		ctx.scale *= 1.2
	end
	return play(ctx)
end

return HeroAttacks
