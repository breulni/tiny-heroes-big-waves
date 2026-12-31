-- The talent tree: three branches of four per hero. Points come from levels, so only from playing. There are more
-- talents than points, which makes it a choice; taking them back is free.
--   mod = what Build changes per rank; the last talent of a branch does something special (see run/Fighters).
local Talents = {}

Talents.MAX_LEVEL = 20 -- one point per level after the first
Talents.NEED = { 0, 2, 4, 7 } -- points already in the branch before this row opens

local function branch(name, ...)
	return { name = name, talents = { ... } }
end
local function t(id, name, max, text, mod)
	return { id = id, name = name, max = max, text = text, mod = mod }
end

Talents.trees = {
	Warrior = {
		branch(
			"Fury",
			t("edge", "Sharp Edge", 3, "+4% damage", { power = 0.04 }),
			t("wide", "Wide Swing", 3, "+5% swing size", { radius = 0.05 }),
			t("crush", "Crushing Blow", 3, "+8% damage on every third blow", { heavy = 0.08 }),
			t("rage", "Bloodlust", 1, "+30% damage below half health", { rage = 0.3 })
		),
		branch(
			"Bulwark",
			t("plates", "Thick Plates", 3, "+8% health", { health = 0.08 }),
			t("will", "Iron Will", 3, "-6% damage taken", { armor = 0.06 }),
			t("mend", "Quick Recovery", 3, "+25% faster healing", { regen = 0.25 }),
			t("breath", "Last Breath", 1, "Survive one deadly hit per battle", { lastBreath = 1 })
		),
		branch(
			"Earth",
			t("cracks", "Deep Cracks", 3, "+6% Earthbreaker size", { skillRadius = 0.06 }),
			t("stone", "Heavy Stone", 3, "+10% Earthbreaker damage", { skillPower = 0.1 }),
			t("restless", "Restless", 3, "-5% Earthbreaker cooldown", { cooldown = 0.05 }),
			t("aftershock", "Aftershock", 1, "A second quake for half damage", { echo = 0.5 })
		),
	},
	Paladin = {
		branch(
			"Light",
			t("guide", "Guiding Light", 3, "+2% damage of defenders near you", { aura = 0.02 }),
			t("reach", "Wide Light", 3, "+10% size of your light", { auraRadius = 0.1 }),
			t("stand", "Firm Stand", 3, "+0.15 s hold on every third blow", { hold = 0.15 }),
			t("grace", "Grace", 1, "Your light heals heroes", { auraHeal = 0.04 })
		),
		branch(
			"Faith",
			t("plates", "Blessed Plates", 3, "+8% health", { health = 0.08 }),
			t("will", "Devotion", 3, "-6% damage taken", { armor = 0.06 }),
			t("mend", "Prayer", 3, "+25% faster healing", { regen = 0.25 }),
			t("breath", "Last Breath", 1, "Survive one deadly hit per battle", { lastBreath = 1 })
		),
		branch(
			"Judgement",
			t("edge", "Righteous Hand", 3, "+5% damage", { power = 0.05 }),
			t("ground", "Wide Ground", 3, "+7% Holy Ground size", { skillRadius = 0.07 }),
			t("restless", "Restless", 3, "-5% Holy Ground cooldown", { cooldown = 0.05 }),
			t("burn", "Judgement Day", 1, "Holy Ground hurts twice as much", { skillPower = 1 })
		),
	},
	Mage = {
		branch(
			"Fire",
			t("edge", "Hot Flames", 3, "+4% damage", { power = 0.04 }),
			t("wide", "Bigger Blasts", 3, "+6% blast size", { radius = 0.06 }),
			t("crush", "Overload", 3, "+8% damage on every third bolt", { heavy = 0.08 }),
			t("nova", "Nova", 1, "Every third bolt explodes 50% wider", { heavyRadius = 0.5 })
		),
		branch(
			"Mind",
			t("reach", "Far Sight", 3, "+5% range", { reach = 0.05 }),
			t("ward", "Ward", 3, "+10% health", { health = 0.1 }),
			t("restless", "Focus", 3, "-5% Meteor cooldown", { cooldown = 0.05 }),
			t("surge", "Arcane Surge", 1, "Kills shorten the Meteor cooldown", { surge = 0.25 })
		),
		branch(
			"Sky",
			t("stone", "Heavy Rock", 3, "+10% Meteor damage", { skillPower = 0.1 }),
			t("cracks", "Big Rock", 3, "+6% Meteor size", { skillRadius = 0.06 }),
			t("daze", "Shockwave", 3, "+0.2 s Meteor stun", { skillHold = 0.2 }),
			t("aftershock", "Twin Meteor", 1, "A second one for half damage", { echo = 0.5 })
		),
	},
	Ranger = {
		branch(
			"Aim",
			t("edge", "Sharp Tips", 3, "+4% damage", { power = 0.04 }),
			t("reach", "Long Draw", 3, "+5% range", { reach = 0.05 }),
			t("crush", "Heavy Arrow", 3, "+8% damage on every third arrow", { heavy = 0.08 }),
			t("giant", "Big Game Hunter", 1, "+30% damage against bosses", { boss = 0.3 })
		),
		branch(
			"Wind",
			t("feet", "Light Feet", 3, "+4% running speed", { speed = 0.04 }),
			t("leather", "Tough Leather", 3, "+8% health", { health = 0.08 }),
			t("dodge", "Dodge", 3, "-6% damage taken", { armor = 0.06 }),
			t("instinct", "Instinct", 1, "Attacks alone as fast as you do", { instinct = 1 })
		),
		branch(
			"Storm",
			t("rain", "Thick Rain", 3, "+1 volley in Arrow Storm", { pulses = 1 }),
			t("cloud", "Wide Storm", 3, "+6% Arrow Storm size", { skillRadius = 0.06 }),
			t("restless", "Restless", 3, "-5% Arrow Storm cooldown", { cooldown = 0.05 }),
			t("freeze", "Freezing Rain", 1, "Arrow Storm slows much more", { slow = 0.25 })
		),
	},
}

-- [classId][talentId] = { talent, branch index, row }
Talents.find = {}
for classId, tree in Talents.trees do
	Talents.find[classId] = {}
	for index, group in tree do
		for row, talent in group.talents do
			Talents.find[classId][talent.id] = { talent = talent, branch = index, row = row }
		end
	end
end

return Talents
