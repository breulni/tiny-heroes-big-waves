-- Global tuning numbers. Hero, monster and map numbers live in their own config files.
return {
	MAX_PLAYERS_PER_RUN = 4,
	TICK = 0.1, -- simulation step in seconds

	START_COINS = 350,
	LIVES = 20,
	WAVES = 20,
	MINI_BOSS_EVERY = 5,
	HP_GROWTH = 1.18,
	BASE_HP = 45,

	-- Share of a solo run's value that every extra player adds.
	COOP_HP_PER_PLAYER = 0.75,
	COOP_COIN_PER_PLAYER = 0.65,

	UPGRADE_COST = { [2] = 1.5, [3] = 2.5 }, -- times the placement cost
	EVOLVE_COST = 3.5, -- times the placement cost, once the champion form is unlocked
	SELL_REFUND = 0.5,

	BOUNTY_BASE = 9,
	BOUNTY_PER_WAVE = 0.7,
	WAVE_BONUS_BASE = 40,
	WAVE_BONUS_PER_WAVE = 6,

	FIRST_PREP_TIME = 45,
	PREP_TIME = 12,
	SPEEDS = { 1, 1.25 },

	TEAM_SIZE = 5,
	MAX_TEAM_SIZE = 6,

	STARTING_STARS = 50, -- one summon to discover the system in the first session
	-- Consolation for a lost run, as share of the win reward, scaled by waves cleared.
	LOSS_STAR_SHARE = 0.25,
	-- Joining at or before this wave still counts as a full run.
	FULL_REWARD_JOIN_WAVE = 3,
}
