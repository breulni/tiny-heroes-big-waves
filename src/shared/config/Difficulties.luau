return {
	ORDER = { "Normal", "Hard", "Nightmare" },
	defs = {
		Normal = {
			name = "Normal",
			hp = 1,
			coins = 1,
			lastStand = true,
			stars = 30,
			luckyTickets = 0,
			color = Color3.fromRGB(110, 205, 100),
		},
		Hard = {
			name = "Hard",
			hp = 1.45,
			coins = 1.04,
			lastStand = true,
			stars = 60,
			luckyTickets = 1,
			color = Color3.fromRGB(255, 160, 50),
		},
		Nightmare = {
			name = "Nightmare",
			hp = 2.1,
			coins = 1.08,
			lastStand = false, -- no safety net here
			stars = 120,
			luckyTickets = 2,
			color = Color3.fromRGB(225, 60, 90),
		},
	},
}
