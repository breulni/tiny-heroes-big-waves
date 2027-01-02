-- How each monster moves. A gait gets the distance walked in radians of stride and returns
-- a height offset, a tilt, and the swing of the legs (arms and other legs follow from it).
local MonsterMotion = {}

local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local CF, ANG = CFrame.new, CFrame.Angles

local gaits = {
	-- upright: real steps with a slight roll of the shoulders
	walk = function(s)
		return abs(cos(s)) * 0.22, ANG(-0.1, sin(s) * 0.1, sin(s) * 0.06), sin(s) * 0.62
	end,
	-- hunched and quick, almost falling forward
	lurch = function(s)
		return abs(cos(s)) * 0.35, ANG(-0.2 - abs(sin(s)) * 0.08, sin(s) * 0.18, sin(s) * 0.11), sin(s) * 0.75
	end,
	-- four legs: the whole back bends with every bound
	gallop = function(s)
		return abs(sin(s)) * 0.9, ANG(sin(s * 2 + 0.9) * 0.2, 0, sin(s) * 0.05), 0
	end,
	skitter = function(s)
		return abs(sin(s * 2)) * 0.25, ANG(0, sin(s * 0.9) * 0.3, sin(s * 2) * 0.09), 0
	end,
	crawl = function(s)
		return abs(sin(s)) * 0.18, ANG(sin(s * 2) * 0.05, sin(s) * 0.1, sin(s) * 0.08), 0
	end,
	fly = function(s)
		return sin(s * 0.5) * 0.9, ANG(-0.25, 0, sin(s * 0.3) * 0.22), 0
	end,
	-- bosses: slow and heavy, the ground is hit on every step
	stomp = function(s)
		local step = sin(s)
		-- drops onto the foot instead of gliding down to it
		return abs(cos(s)) ^ 0.5 * 0.7, ANG(-0.07, step * 0.1, step * 0.075), step * 0.55
	end,
}

local byKind = {
	Blobbin = "lurch",
	SnowLump = "lurch",
	CinderBug = "lurch",
	Husk = "lurch",
	Drowner = "lurch",
	Voidspawn = "lurch",
	Scamper = "gallop",
	Gravehound = "gallop",
	MarshLeaper = "gallop",
	RiftStalker = "gallop",
	SkaterCrab = "skitter",
	MagmaShell = "crawl",
	AshBat = "fly",
	ScarabSwarm = "fly",
}

function MonsterMotion.get(kind, def)
	local gait = if def.boss then "stomp" else byKind[kind] or "walk"
	-- big monsters take longer strides
	return gaits[gait], 1.15 / math.sqrt(def.size)
end

-- Moves on top of walking. Each gets its progress 0 to 1 and the height of the monster, and returns
-- an offset of the body and how far both arms are raised.
local acts = {
	-- rears up until the blow falls
	windup = function(a, height)
		local up = sin(math.min(a * 1.25, 1) * pi / 2)
		return CF(0, up * height * 0.03, sin(a * 60) * 0.06 * a) * ANG(up * 0.24, 0, 0), up * 2.5
	end,
	slam = function(a, height)
		local down = (1 - a) ^ 2
		return CF(0, -down * height * 0.05, 0) * ANG(-0.42 * down, 0, 0), 0.7 * down
	end,
	-- roars with arms wide
	roar = function(a)
		local open = sin(math.min(a * 2.2, 1) * pi / 2) * math.min((1 - a) * 5, 1)
		return CF(sin(a * 70) * 0.05 * open, 0, 0) * ANG(open * 0.26, 0, 0), open * 1.5
	end,
	-- knocked off balance: sways with its guard down
	stagger = function(a, height)
		local deep = math.min(a * 14, 1) * math.min((1 - a) * 5, 1)
		return CF(sin(a * 22) * height * 0.03 * deep, -height * 0.08 * deep, 0) * ANG(
			-0.34 * deep,
			0,
			sin(a * 11) * 0.12 * deep
		),
			-0.5 * deep
	end,
	-- climbs out of the ground
	crawl = function(a, height)
		return CF(0, -height * 0.9 * (1 - a) ^ 2, 0) * ANG(-0.5 * (1 - a), 0, 0), 2 * (1 - a)
	end,
	-- lies dead, then is pulled upright
	revive = function(a, height)
		local down = if a < 0.35 then math.min(a * 8, 1) else 1 - ((a - 0.35) / 0.65) ^ 2
		return CF(0, down * height * 0.06, down * height * 0.2) * ANG(down * 1.45, 0, 0), -down * 0.6
	end,
}

function MonsterMotion.act(kind: string, a: number, height: number): (CFrame, number)
	return acts[kind](a, height)
end

return MonsterMotion
