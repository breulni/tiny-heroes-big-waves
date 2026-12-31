-- What the heroes of the players can wear: weapons and armor. Looks only: nothing in here is ever read by the fight.
-- Every look is either earned by playing (goal) or bought with stars, which are earned by playing too.
--   weapon: shape (models/Weapons) + finish (config/Finishes)
--   armor:  finish + extras (models/Extras)
--   goal:   { stat, amount }, see Wardrobe.GOALS
local Looks = { ORDER = {}, defs = {} }

Looks.SLOTS = { "weapon", "armor" }

local function add(classId, slot, name, finish, how, rest)
	local id = `{classId}_{string.gsub(name, "[^%a]", "")}`
	local def = { name = name, class = classId, slot = slot, finish = finish }
	if type(how) == "number" then
		def.stars = how
	else
		def.goal = how
	end
	for key, value in rest do
		def[key] = value
	end
	Looks.defs[id] = def
	table.insert(Looks.ORDER, id)
end

local function weapon(classId, shape, finish, name, how)
	add(classId, "weapon", name, finish, how, { shape = shape })
end

local function armor(classId, finish, extras, name, how)
	add(classId, "armor", name, finish, how, { extras = extras })
end

local W, R = "Warrior", "Ranger"

weapon(W, "longsword", "steel", "Knight's Sword", { "runs", 1 })
weapon(W, "axe", "steel", "Woodcutter's Axe", { "kills", 200 })
weapon(W, "crescent", "blood", "Blood Moon", { "waves", 40 })
weapon(W, "flame", "sun", "Flamebrand", { "wins", 3 })
weapon(W, "axe", "ember", "Cinder Axe", { "bosses", 8 })
weapon(W, "mace", "bone", "Bonecrusher", { "kills", 1500 })
weapon(W, "greatsword", "ember", "Dragonfang", { "maps", 7 })
weapon(W, "crystal", "frost", "Winter's Heart", { "waves", 200 })
weapon(W, "hammer", "gold", "Golden Judge", { "wins", 15 })
weapon(W, "saw", "blood", "Ripjaw", { "bosses", 40 })
weapon(W, "twinaxe", "void", "Void Reaper", { "bestEndless", 20 })
weapon(W, "twinaxe", "gold", "Kingmaker", { "maps", 14 })
weapon(W, "longsword", "royal", "King's Oath", 200)
weapon(W, "longsword", "rose", "Rosethorn", 250)
weapon(W, "axe", "jade", "Jade Cleaver", 250)
weapon(W, "crescent", "ocean", "Tidecutter", 300)
weapon(W, "mace", "venom", "Plague Star", 350)
weapon(W, "saw", "bone", "Sharktooth", 400)
weapon(W, "crescent", "ghost", "Phantom Edge", 450)
weapon(W, "flame", "venom", "Viper Tongue", 500)
weapon(W, "hammer", "storm", "Thunderhead", 600)
weapon(W, "greatsword", "obsidian", "Nightfall", 700)
weapon(W, "crystal", "galaxy", "Starshard", 900)

weapon(R, "longbow", "steel", "Hunter's Bow", { "runs", 1 })
weapon(R, "thorn", "venom", "Viperthorn", { "kills", 200 })
weapon(R, "recurve", "ocean", "Tidecaller", { "waves", 40 })
weapon(R, "shard", "frost", "Frostbite", { "wins", 3 })
weapon(R, "horn", "bone", "Old Ram", { "bosses", 8 })
weapon(R, "recurve", "ember", "Cinderstring", { "kills", 1500 })
weapon(R, "horn", "sun", "Sunhorn", { "maps", 7 })
weapon(R, "winged", "gold", "Seraph", { "wins", 15 })
weapon(R, "warbow", "blood", "Warmonger", { "bosses", 40 })
weapon(R, "warbow", "void", "Voidpiercer", { "bestEndless", 20 })
weapon(R, "warbow", "gold", "Gilded Fury", { "maps", 14 })
weapon(R, "longbow", "jade", "Jade Longbow", 200)
weapon(R, "longbow", "rose", "Rosewood", 250)
weapon(R, "recurve", "royal", "King's Guard", 300)
weapon(R, "thorn", "blood", "Bloodbriar", 400)
weapon(R, "winged", "ghost", "Banshee", 500)
weapon(R, "winged", "storm", "Stormwing", 600)
weapon(R, "warbow", "obsidian", "Black Sun", 700)
weapon(R, "shard", "galaxy", "Comet", 900)

armor(W, "royal", { "plume" }, "Royal Guard", { "waves", 25 })
armor(W, "blood", { "cape" }, "Warlord", { "wins", 5 })
armor(W, "ember", { "horns" }, "Hellforged", { "bosses", 20 })
armor(W, "gold", { "crown" }, "Golden King", { "maps", 10 })
armor(W, "sun", { "halo", "cape" }, "Dawnbreaker", { "bestEndless", 15 })
armor(W, "jade", { "plume" }, "Jade Guardian", 300)
armor(W, "frost", { "spikes" }, "Frostplate", 400)
armor(W, "ghost", { "cape" }, "Fallen Captain", 500)
armor(W, "obsidian", { "horns", "cape" }, "Dread Knight", 800)
armor(W, "storm", { "wings" }, "Stormbringer", 900)

armor(R, "venom", { "cape" }, "Viper", { "waves", 25 })
armor(R, "blood", { "cape", "plume" }, "Crimson Stalker", { "wins", 5 })
armor(R, "ember", { "horns" }, "Ashwalker", { "bosses", 20 })
armor(R, "gold", { "crown" }, "Forest King", { "maps", 10 })
armor(R, "galaxy", { "halo", "cape" }, "Stargazer", { "bestEndless", 15 })
armor(R, "ocean", { "plume" }, "Tidewatcher", 300)
armor(R, "frost", { "spikes" }, "Winterstalker", 400)
armor(R, "ghost", { "halo" }, "Lost Spirit", 500)
armor(R, "void", { "horns", "cape" }, "Voidwalker", 800)
armor(R, "jade", { "wings" }, "Fae Warden", 900)

return Looks
