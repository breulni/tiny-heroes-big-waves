-- One season track. Cosmetics and stars only, never power. Tier n needs n * XP_PER_TIER experience.
local BattlePass = {
	SEASON = 1,
	SEASON_NAME = "Season 1: First Wave",
	XP_PER_TIER = 300,
	XP_PER_WAVE = 10,
	XP_WIN = 100,
	XP_QUEST = 100,
	tiers = {},
}
-- { stars = n } or { skin = skinId }
for tier = 1, 20 do
	BattlePass.tiers[tier] = { free = { stars = if tier % 5 == 0 then 30 else 10 }, premium = { stars = 25 } }
end
BattlePass.tiers[1].premium = { skin = "BramGalaxy" }
BattlePass.tiers[10].premium = { skin = "BertaNeon" }
BattlePass.tiers[20].premium = { skin = "CrystalAurora" }
BattlePass.tiers[20].free = { stars = 60 }

return BattlePass
