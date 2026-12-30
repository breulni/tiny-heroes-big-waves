-- Summon odds and evolution costs. Odds are percentages and always shown in the summon UI.
local Rarities = {
	ORDER = { "common", "rare", "epic", "legendary" },
	SUMMON_COST = 50,
	PITY = 30, -- after this many summons without epic or better, the next one is guaranteed
	ODDS = { common = 70, rare = 22, epic = 7, legendary = 1 },
	-- Used by Lucky Tickets, earned by winning on Hard or Nightmare. Never sold.
	LUCKY_ODDS = { common = 55, rare = 32, epic = 11, legendary = 2 },
	defs = {
		common = {
			name = "Common",
			color = Color3.fromRGB(120, 200, 110),
			copies = 3,
			stars = 40,
			refund = 5,
		},
		rare = { name = "Rare", color = Color3.fromRGB(70, 150, 255), copies = 2, stars = 60, refund = 10 },
		epic = { name = "Epic", color = Color3.fromRGB(180, 90, 255), copies = 1, stars = 80, refund = 25 },
		legendary = {
			name = "Legendary",
			color = Color3.fromRGB(255, 180, 40),
			copies = 1,
			stars = 100,
			refund = 50,
		},
	},
}

-- Odds of the guaranteed summon: only epic and legendary, keeping their normal ratio.
function Rarities.guaranteed(odds)
	local total = odds.epic + odds.legendary
	return { common = 0, rare = 0, epic = odds.epic / total * 100, legendary = odds.legendary / total * 100 }
end

-- The odds that really apply to a player's next summon, given the pity counter. The UI shows these.
function Rarities.current(odds, pity)
	return if (pity or 0) >= Rarities.PITY then Rarities.guaranteed(odds) else odds
end

return Rarities
