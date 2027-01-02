-- The character of a wave: what comes, and who has the best answer. server/run/Waves decides which wave gets which.
--   best   = "hero", "defenders" or "both"
--   health = share of the ordinary health of this wave it brings. Fast monsters leave less time to hit them.
--   spread = seconds over which the wave walks in, without it Balance.WAVE_SPREAD
local Maps = require(script.Parent.Maps)
local Monsters = require(script.Parent.Monsters)

local WaveKinds = {}

WaveKinds.defs = {
	horde = {
		name = "Horde",
		tip = "A bit of everything. Fight together.",
		best = "both",
		health = 1,
	},
	rush = {
		name = "Stampede",
		tip = "Fast ones, close together. Let your defenders mow them down.",
		best = "defenders",
		health = 0.9,
		spread = 6,
	},
	wall = {
		name = "Shield Wall",
		tip = "Defenders barely scratch the shields. Break them yourself!",
		best = "hero",
		health = 1,
		-- share = size of the shield against the health of the monster; what a hit of a defender or hero counts
		brace = { share = 0.35, defender = 0.35, hero = 4 },
	},
	wings = {
		name = "Winged Escort",
		tip = "Fliers cover a brute. You need defenders that hit air.",
		best = "defenders",
		health = 0.95,
	},
	pincer = {
		name = "Pincer",
		tip = "Two gates at once, in two pushes. Split up.",
		best = "both",
		health = 1,
	},
	mini = {
		name = "Champion",
		tip = "A mini boss with an escort. Take it on yourself.",
		best = "hero",
		health = 1,
	},
	final = {
		name = "Final Boss",
		tip = "Dodge the marks on the ground. Break the ward at half health!",
		best = "both",
		health = 1,
	},
}

-- What to call this wave; a final wave carries the name of the boss.
function WaveKinds.title(id: string, mapId: string): string
	return if id == "final" then Monsters[Maps.defs[mapId].monsters.final].name else WaveKinds.defs[id].name
end

return WaveKinds
