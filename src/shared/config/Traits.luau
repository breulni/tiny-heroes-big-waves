-- Small permanent bonuses. Every trait is equally likely, odds are shown in the UI.
return {
	ORDER = { "Strong", "Swift", "Farsighted", "Thrifty", "Focused", "Fortunate" },
	REROLL_STARS = 25,
	defs = {
		Strong = { name = "Strong", text = "+6% damage", damage = 1.06 },
		Swift = { name = "Swift", text = "+6% attack speed", interval = 1 / 1.06 },
		Farsighted = { name = "Farsighted", text = "+6% range", range = 1.06 },
		Thrifty = { name = "Thrifty", text = "-6% coin cost", cost = 0.94 },
		Focused = { name = "Focused", text = "-10% special cooldown", cooldown = 0.9 },
		Fortunate = { name = "Fortunate", text = "+4% damage and +3% range", damage = 1.04, range = 1.03 },
	},
}
