-- One attack move per hero, as offsets from the resting pose.
-- Models face -Z. Positive X rotation tips the top backwards and lifts things held in front.
local HeroMotion = {}

local CF, ANG = CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local IDENTITY = CFrame.identity

-- 0 -> 1 -> 0 over the part of t between a and b
local function pulse(t, a, b)
	if t <= a or t >= b then
		return 0
	end
	return sin((t - a) / (b - a) * pi)
end

-- wind up until `release`, then a fast follow through that eases back
local function strike(t, release)
	if t < release then
		return sin(t / release * pi / 2), 0
	end
	local back = (t - release) / (1 - release)
	return math.max(0, 1 - back * 4), sin(math.min(back * 1.6, 1) * pi / 2) * (1 - back * back)
end

local moves = {
	-- big overhand throw with a hop
	BakerBram = {
		time = 0.45,
		pose = function(t)
			local wind, hit = strike(t, 0.3)
			return CF(0, pulse(t, 0.2, 0.7) * 0.9, 0) * ANG(wind * 0.3 - hit * 0.35, 0, 0),
				CF(0, wind * 0.9, wind * 0.8 - hit * 0.9) * ANG(wind * 1.6 - hit * 0.5, 0, 0)
		end,
	},
	-- rod back over the head, then whipped forward
	FisherFinn = {
		time = 0.45,
		pose = function(t)
			local wind, hit = strike(t, 0.3)
			return ANG(wind * 0.28 - hit * 0.3, 0, 0), ANG(wind * 1.0 - hit * 1.1, 0, 0)
		end,
	},
	-- pointing wiggle that sends the bees off
	BeeKeeperBea = {
		time = 0.34,
		pose = function(t)
			local kick = sin(t * pi)
			return CF(0, kick * 0.5, 0) * ANG(0, sin(t * pi * 4) * 0.25, sin(t * pi * 2) * 0.12),
				CF(0, kick * 0.3, -kick * 0.9) * ANG(-kick * 0.7, 0, 0)
		end,
	},
	-- hammer high, then slammed down with a squat
	BlacksmithBerta = {
		time = 0.34,
		pose = function(t)
			local wind, hit = strike(t, 0.35)
			return CF(0, wind * 0.5 - hit * 0.2, 0) * ANG(wind * 0.2 - hit * 0.45, 0, 0),
				ANG(wind * 0.7 - hit * 1.7, 0, 0)
		end,
	},
	-- tips the watering can over the path
	GardenerGwen = {
		time = 0.6,
		pose = function(t)
			local kick = sin(t * pi)
			return CF(0, pulse(t, 0, 0.35) * 0.6, 0) * ANG(-kick * 0.28, 0, 0),
				CF(0, kick * 0.8, -kick * 0.3) * ANG(-kick * 0.8, 0, 0)
		end,
	},
	-- cannon recoil
	PiratePip = {
		time = 0.6,
		pose = function(t)
			local kick = if t < 0.12 then t / 0.12 else (1 - (t - 0.12) / 0.88) ^ 2
			return CF(0, 0, kick * 0.45) * ANG(kick * 0.22, 0, 0),
				CF(0, kick * 0.15, kick * 1.3) * ANG(kick * 0.45, 0, 0)
		end,
	},
	-- floats up and thrusts the orb forward
	WizardWisp = {
		time = 0.45,
		pose = function(t)
			local kick = sin(t * pi)
			return CF(0, kick * 1.1, 0) * ANG(-kick * 0.18, 0, 0),
				CF(0, kick * 0.5, -kick * 1.2) * ANG(kick * 0.3, 0, 0)
		end,
	},
	-- head rears back, then breathes forward
	DragonPupDodo = {
		time = 0.4,
		pose = function(t)
			local wind, hit = strike(t, 0.22)
			return CF(0, wind * 0.3, wind * 0.3 - hit * 0.4) * ANG(wind * 0.2 - hit * 0.22, 0, 0),
				CF(0, 0, wind * 0.4 - hit * 0.7) * ANG(wind * 0.5 - hit * 0.3, 0, 0)
		end,
	},
}

local FALLBACK = {
	time = 0.32,
	pose = function(t)
		return CF(0, sin(t * pi) * 0.35, 0), IDENTITY
	end,
}

function HeroMotion.get(heroId)
	return moves[heroId] or FALLBACK
end

return HeroMotion
