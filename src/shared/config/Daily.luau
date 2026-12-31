return {
	REWARDS = { 10, 15, 20, 25, 30, 40, 60 }, -- stars for day 1 to 7, then it starts over
	QUEST_STARS = 25,
	-- One quest per day, the same for everyone, picked from the UTC day number.
	-- event = the counter the server raises.
	QUESTS = {
		{ id = "win2", event = "win", goal = 2, text = "Win 2 runs" },
		{ id = "bosses", event = "boss", goal = 5, text = "Defeat 5 bosses" },
		{ id = "waves", event = "wave", goal = 30, text = "Clear 30 waves" },
		{ id = "place", event = "place", goal = 25, text = "Place 25 defenders" },
		{ id = "special", event = "special", goal = 30, text = "Use 30 special attacks" },
		{ id = "evolve", event = "evolve", goal = 2, text = "Evolve 2 defenders into Champions" },
	},
}
