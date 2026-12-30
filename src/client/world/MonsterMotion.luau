-- How each monster walks: given the distance walked in "steps" it returns a height offset and a tilt.
local MonsterMotion = {}

local sin, abs = math.sin, math.abs
local ANG = CFrame.Angles

local gaits = {
	-- blobs: big bouncy hops that lean forward in the air
	hop = function(s)
		local up = abs(sin(s))
		return up * 1.3, ANG(-up * 0.22, 0, sin(s) * 0.06)
	end,
	-- small quick ones: rapid low hops with a wiggle
	scurry = function(s)
		return abs(sin(s * 1.8)) * 0.55, ANG(-0.12, sin(s * 1.8) * 0.2, sin(s * 1.8) * 0.14)
	end,
	waddle = function(s)
		return abs(sin(s)) * 0.35, ANG(0, sin(s) * 0.08, sin(s) * 0.22)
	end,
	-- long gliding strokes, leaning into each one
	skate = function(s)
		return 0, ANG(-0.1, sin(s * 0.6) * 0.35, sin(s * 0.6) * 0.24)
	end,
	fly = function(s)
		return sin(s * 0.8) * 0.9, ANG(-0.15, 0, sin(s * 0.4) * 0.18)
	end,
	-- bosses: slow and heavy, with a hang at the top and a hard landing
	stomp = function(s)
		local step = sin(s * 0.7)
		return abs(step) ^ 0.5 * 0.55, ANG((abs(step) - 0.6) * 0.07, 0, step * 0.075)
	end,
}

local byKind = {
	Blobbin = "hop",
	Scamper = "scurry",
	Stumpling = "waddle",
	SnowLump = "hop",
	SkaterCrab = "skate",
	IceBrute = "waddle",
	CinderBug = "scurry",
	MagmaShell = "waddle",
	AshBat = "fly",
}

function MonsterMotion.get(kind, def)
	if def.boss then
		return gaits.stomp
	end
	return gaits[byKind[kind] or (if def.flying then "fly" else "waddle")]
end

return MonsterMotion
