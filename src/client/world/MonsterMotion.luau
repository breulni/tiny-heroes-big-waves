-- How each monster moves. A gait gets the distance walked in radians of stride and returns
-- a height offset, a tilt, and the swing of the legs (arms and other legs follow from it).
local MonsterMotion = {}

local sin, cos, abs = math.sin, math.cos, math.abs
local ANG = CFrame.Angles

local gaits = {
	-- upright: real steps with a slight roll of the shoulders
	walk = function(s)
		return abs(cos(s)) * 0.22, ANG(-0.08, sin(s) * 0.09, sin(s) * 0.05), sin(s) * 0.62
	end,
	-- hunched and quick, almost falling forward
	lurch = function(s)
		return abs(cos(s)) * 0.35, ANG(-0.16, sin(s) * 0.16, sin(s) * 0.1), sin(s) * 0.75
	end,
	-- four legs: the whole back bends with every bound
	gallop = function(s)
		return abs(sin(s)) * 0.9, ANG(sin(s * 2 + 0.9) * 0.17, 0, sin(s) * 0.04), 0
	end,
	skitter = function(s)
		return abs(sin(s * 2)) * 0.25, ANG(0, sin(s * 0.9) * 0.3, sin(s * 2) * 0.09), 0
	end,
	crawl = function(s)
		return abs(sin(s)) * 0.18, ANG(sin(s * 2) * 0.05, sin(s) * 0.1, sin(s) * 0.07), 0
	end,
	fly = function(s)
		return sin(s * 0.5) * 0.9, ANG(-0.2, 0, sin(s * 0.3) * 0.2), 0
	end,
	-- bosses: slow and heavy, the ground is hit on every step
	stomp = function(s)
		local step = sin(s)
		return abs(cos(s)) ^ 0.6 * 0.5, ANG(-0.05, step * 0.08, step * 0.06), step * 0.5
	end,
}

local byKind = {
	Blobbin = "lurch",
	SnowLump = "lurch",
	CinderBug = "lurch",
	Scamper = "gallop",
	Gravehound = "gallop",
	SkaterCrab = "skitter",
	MagmaShell = "crawl",
	AshBat = "fly",
}

function MonsterMotion.get(kind, def)
	local gait = if def.boss then "stomp" else byKind[kind] or "walk"
	-- big monsters take longer strides
	return gaits[gait], 1.15 / math.sqrt(def.size)
end

return MonsterMotion
