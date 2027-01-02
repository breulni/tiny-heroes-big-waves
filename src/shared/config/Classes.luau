-- The heroes a player can be. One is picked before a mission; it walks and fights, defenders hold their spot.
-- Damage (power) is a share of the health of an ordinary monster in the wave of that moment, so a hero stays useful
-- from the first wave to the last without ever replacing the defenders.
--   attack: reach = how far it looks for a monster, radius = size of the blow, air = factor against fliers
--   skill:  one big move with a cooldown in seconds
--   bond:   how the defenders profit from this hero, see server/run/Bonds. name and text are shown to the player.
-- Everything here runs in real seconds, whatever the game speed is; damage grows with the speed instead.
local rgb = Color3.fromRGB

local Classes = {}

Classes.ORDER = { "Warrior", "Paladin", "Mage", "Ranger" }
Classes.FIRST = "Warrior"
Classes.REGEN = 0.12 -- share of full health per second
Classes.REGEN_AFTER = 3 -- seconds without a scratch
Classes.DOWN_TIME = 6 -- seconds a beaten hero is out
Classes.COMBO = 3 -- every third blow in a row is the heavy one
Classes.COMBO_BREAK = 1.4
-- Hits in a row, counted while you press attack yourself. It is the player that gets rewarded here, never a look.
Classes.STREAK_BREAK = 2.5 -- seconds without a hit
Classes.STREAKS = {
	{ hits = 10, bonus = 0.05, name = "FIERCE" },
	{ hits = 30, bonus = 0.1, name = "SAVAGE" },
	{ hits = 75, bonus = 0.15, name = "UNSTOPPABLE" },
}
-- A hero whose player does not attack keeps fighting alone: slower and without the heavy blow, so about half as strong.
Classes.AUTO_AFTER = 1 -- seconds after the last attack of the player
Classes.AUTO_SLOWER = 1.6

Classes.defs = {
	Warrior = {
		name = "Warrior",
		role = "Front line",
		blurb = "Wades into the horde and sends it flying.",
		traits = { "Hits whole groups", "Very tough", "Weak against fliers" },
		color = rgb(255, 110, 50),
		open = true,
		bond = {
			id = "sunder",
			name = "SUNDER",
			text = "Your third blow breaks monsters open: defenders deal 45% more damage to them.",
			time = 4,
			skillTime = 6, -- after Earthbreaker
			bonus = 0.45,
			stagger = 0.25, -- seconds the third blow stops them
		},
		speed = 25,
		health = 220,
		attack = {
			interval = 0.55,
			reach = 13,
			radius = 8.5,
			power = 0.071,
			heavy = 1.8,
			push = 3,
			most = 8,
			air = 0.5,
		},
		skill = {
			id = "Earthbreaker",
			name = "Earthbreaker",
			text = "Shatters the ground: hits everything around you and stuns it.",
			icon = "strike",
			cooldown = 12,
			radius = 16,
			power = 0.45,
			hold = 1.2,
			push = 8,
		},
	},
	Paladin = {
		name = "Paladin",
		role = "Protector",
		blurb = "Holds the line and strengthens every defender nearby.",
		traits = { "Defenders near you hit harder", "The toughest hero", "Low damage" },
		color = rgb(255, 206, 90),
		open = true,
		bond = {
			id = "light",
			name = "LIGHT",
			text = "Defenders in your light deal 20% more damage, on holy ground 55%.",
		},
		speed = 24,
		health = 270,
		-- the light around the hero: bonus damage of defenders inside
		aura = { radius = 20, bonus = 0.2 },
		attack = {
			interval = 0.6,
			reach = 13,
			radius = 8,
			power = 0.055,
			heavy = 1.8,
			push = 2,
			most = 6,
			air = 0.5,
			hold = 0.35, -- the heavy blow stops monsters for a moment
		},
		-- heal = share of full health per pulse for every hero inside; bonus = extra damage of defenders inside
		skill = {
			id = "HolyGround",
			name = "Holy Ground",
			text = "Bright ground: heals heroes, slows monsters and makes defenders inside much stronger.",
			icon = "shield",
			cooldown = 15,
			radius = 17,
			power = 0.03,
			pulses = 12,
			every = 0.5,
			slow = 0.35,
			heal = 0.05,
			bonus = 0.35,
		},
	},
	Mage = {
		name = "Mage",
		role = "Destroyer",
		blurb = "Wipes out hordes from afar, but breaks easily.",
		traits = { "Bolts explode in groups", "Biggest skill of all", "Breaks very easily" },
		color = rgb(120, 150, 255),
		open = true,
		-- most = how many poisoned or burning monsters explode at once, per bolt and per Meteor
		bond = {
			id = "ignite",
			name = "IGNITE",
			text = "Your fire blows up the poison and flames of defenders, on everything close by.",
			factor = 2.5,
			radius = 7,
			most = 2,
			skillMost = 8,
		},
		speed = 26,
		ranged = true,
		health = 110,
		attack = {
			interval = 0.8,
			reach = 40,
			radius = 5.5, -- of the explosion
			power = 0.075,
			heavy = 1.8,
			push = 0,
			most = 5,
			air = 1.1,
		},
		skill = {
			id = "Meteor",
			name = "Meteor",
			text = "A burning rock falls on the thickest part of the horde and stuns what survives.",
			icon = "flame",
			cooldown = 15,
			reach = 52,
			radius = 14,
			power = 0.5,
			wait = 0.6, -- seconds the rock is falling
			hold = 0.6,
		},
	},
	Ranger = {
		name = "Ranger",
		role = "Hunter",
		blurb = "Fast on their feet, deadly from far away.",
		traits = { "Shoots very far", "Best against fliers", "Easily hurt" },
		color = rgb(110, 230, 100),
		open = true,
		bond = {
			id = "mark",
			name = "MARK",
			text = "Your third arrow marks a monster: every defender in range shoots it, for 35% more damage.",
			time = 5,
			bonus = 0.35,
		},
		speed = 30,
		ranged = true,
		health = 130,
		-- pierce = monsters behind the first one that the arrow still goes through
		attack = {
			interval = 0.5,
			reach = 48,
			width = 3.5,
			pierce = 2,
			power = 0.061,
			heavy = 1.8,
			push = 0,
			air = 1.6,
		},
		skill = {
			id = "ArrowStorm",
			name = "Arrow Storm",
			text = "A rain of arrows on the thickest part of the horde.",
			icon = "strike",
			cooldown = 14,
			reach = 60,
			radius = 15,
			power = 0.045,
			pulses = 7,
			every = 0.3,
			slow = 0.4,
		},
	},
}

-- The class with this id, only when it can be played.
function Classes.get(id: any)
	local def = type(id) == "string" and Classes.defs[id] or nil
	return if def and def.open then def else nil
end

-- The highest rank reached with this many hits in a row.
function Classes.streak(hits: number)
	local best
	for _, rank in Classes.STREAKS do
		if hits >= rank.hits then
			best = rank
		end
	end
	return best
end

return Classes
