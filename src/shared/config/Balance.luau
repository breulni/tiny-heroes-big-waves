-- Global tuning numbers. Hero, monster and map numbers live in their own config files.
return {
	MAX_PLAYERS_PER_RUN = 4,
	TICK = 0.1, -- simulation step in seconds

	LIVES = 20,
	WAVES = 20, -- endless rhythm and maps that do not say otherwise
	MINI_BOSS_EVERY = 5,
	HP_GROWTH = 1.18,
	BASE_HP = 45,
	-- Extra health in ordinary waves, reached at PRESSURE_FULL_WAVE. Without it nothing threatens the crystal
	-- until the final boss, which keeps its own health.
	PRESSURE = 2.4,
	PRESSURE_FROM_WAVE = 2,
	PRESSURE_FULL_WAVE = 6,

	-- Someone who never won gets weaker monsters on the first map after each defeat, so nobody gets stuck there.
	MERCY_PER_LOSS = 0.12,
	MERCY_MAX_LOSSES = 3,

	-- Share of a solo run's value that every extra player adds.
	COOP_HP_PER_PLAYER = 1.15,
	COOP_COIN_PER_PLAYER = 0.65,

	UPGRADE_COST = { [2] = 1.5, [3] = 2.5 }, -- times the placement cost
	EVOLVE_COST = 2.5, -- times the placement cost, once the champion form is unlocked
	SELL_REFUND = 0.5,

	BOUNTY_BASE = 9,
	BOUNTY_PER_WAVE = 0.7,
	WAVE_BONUS_BASE = 40,
	WAVE_BONUS_PER_WAVE = 6,

	FIRST_PREP_TIME = 30,
	PREP_TIME = 6,
	WAVE_SPREAD = 12, -- seconds over which a wave walks in
	-- Overdrive: the whole team attacks this much faster for a while, charged by kills (bosses count five times).
	OVERDRIVE_PER_KILL = 1 / 40,
	OVERDRIVE_TIME = 6,
	OVERDRIVE_RATE = 2,
	-- A special attack nobody uses goes off by itself: a moment later and weaker, so pressing it yourself pays.
	AUTO_SPECIAL_WAIT = 4, -- seconds the player gets first
	AUTO_SPECIAL_POWER = 0.65, -- share of the damage
	AUTO_SPECIAL_CROWD = 2, -- not for a single monster, unless it is a boss
	EARLY_COINS = 3, -- per second of waiting that is skipped by calling the wave
	-- Last Stand: once per run, when this few lives are left, the crystal throws everything back.
	LAST_STAND_LIVES = 5,
	LAST_STAND_STUDS = 45,
	LAST_STAND_HOLD = 2.5,
	SPEEDS = { 1, 1.5, 2 },

	-- The turning point of a final boss, see server/run/Bosses.
	WARD = {
		turns = { 0.5 }, -- share of health where the ward goes up
		turnsNightmare = { 0.5, 0.25 },
		health = 0.1, -- share of the health of the boss
		time = 9, -- seconds to break it
		defender = 0.2, -- share of the damage of a defender that counts
		hero = 1, -- five times as much as a defender
		reel = 3, -- seconds the boss stands dazed when it breaks
		weakness = 0.5, -- extra damage from everybody meanwhile
		radius = 45, -- when it holds: defenders this close are stunned
		stun = 3,
		faster = 1.25, -- attacks in every next phase
	},

	TEAM_SIZE = 5,
	MAX_TEAM_SIZE = 6,

	STARTING_STARS = 50, -- one summon to discover the system in the first session
	-- Consolation for a lost run, as share of the win reward, scaled by waves cleared.
	LOSS_STAR_SHARE = 0.6,
	-- Joining at or before this wave still counts as a full run.
	FULL_REWARD_JOIN_WAVE = 2,
	STAR_WAVES = 12, -- a map with this many waves pays exactly the stars of its difficulty
	COOP_STAR_BONUS = 0.1, -- extra stars per teammate who played at least half the waves
}
