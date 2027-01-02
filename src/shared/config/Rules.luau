-- Hard and Nightmare change the rules: one rule per map. What a rule does is in server/run/RuleEngine, under its id.
-- A new rule: an entry in `defs`, its map in `MAPS`, and a handler in RuleEngine.
--   text / strongText = what the player reads on Hard / on Nightmare
--   Hard, Nightmare   = the numbers that differ
local Rules = {}

-- Maps without a rule yet: FrozenHarbor, VolcanoPath, ShatteredCrown, BlackMire.
Rules.MAPS = {
	SunnyVillage = "roots",
	SunTombs = "sandstorm",
	AbyssGate = "shift",
}

Rules.defs = {
	roots = {
		name = "Grasping Roots",
		text = "Roots grab your best defender. Stand next to it or hit the roots to free it.",
		strongText = "Roots grab two defenders at once. Stand next to them or hit the roots to free them.",
		fromWave = 2,
		first = 4, -- seconds into the wave
		every = 15,
		time = 14, -- seconds until a defender gets loose by itself
		near = 8, -- studs a hero has to be close
		free = 1, -- real seconds a hero has to stay
		reach = 12, -- a blow this close cuts the roots at once
		Hard = { count = 1 },
		Nightmare = { count = 2 },
	},
	sandstorm = {
		name = "Sandstorm",
		text = "Every other wave a storm blinds your defenders. Near a hero they see everything.",
		strongText = "Every wave a storm blinds your defenders. Near a hero they see everything.",
		fromWave = 2,
		first = 2,
		time = 24,
		near = 24,
		Hard = { every = 2, blind = 0.35 },
		Nightmare = { every = 1, blind = 0.45 },
	},
	shift = {
		name = "Shifting Gates",
		text = "Halfway through a wave the rest comes from another gate.",
		strongText = "Twice per wave the rest comes from another gate.",
		warning = 3, -- seconds before it happens
		Hard = { times = 1 },
		Nightmare = { times = 2 },
	},
}

local made = {}

-- nil on Normal, in Endless (which is Normal) and on maps without a rule.
function Rules.of(mapId: string, difficultyId: string)
	local id = Rules.MAPS[mapId]
	local def = id and Rules.defs[id]
	local own = def and def[difficultyId]
	if not own then
		return nil
	end
	local key = mapId .. difficultyId
	if not made[key] then
		local rule = table.clone(def)
		for name, value in own do
			rule[name] = value
		end
		rule.id = id
		rule.strong = difficultyId == "Nightmare"
		rule.text = if rule.strong then def.strongText else def.text
		rule.Hard, rule.Nightmare, rule.strongText = nil, nil, nil
		made[key] = table.freeze(rule)
	end
	return made[key]
end

return Rules
