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

local W, R, P, M = "Warrior", "Ranger", "Paladin", "Mage"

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

weapon(P, "mace", "holy", "Vow of Dawn", { "runs", 1 })
weapon(P, "longsword", "frost", "Silver Oath", { "kills", 200 })
weapon(P, "hammer", "ember", "Forge Fist", { "waves", 40 })
weapon(P, "axe", "gold", "Sun Cleaver", { "wins", 3 })
weapon(P, "mace", "void", "Eclipse", { "bosses", 8 })
weapon(P, "greatsword", "holy", "Saint's Edge", { "maps", 7 })
weapon(P, "hammer", "galaxy", "Star Hammer", { "bestEndless", 20 })
weapon(P, "mace", "jade", "Jade Bell", 250)
weapon(P, "hammer", "rose", "Rose Gavel", 350)
weapon(P, "crystal", "gold", "Radiance", 600)
weapon(P, "twinaxe", "royal", "Crownsplitter", 700)
weapon(P, "hammer", "obsidian", "Dusk Hammer", 900)

weapon(M, "orb", "blood", "Blood Orb", { "runs", 1 })
weapon(M, "brazier", "sun", "Torch of Ages", { "kills", 200 })
weapon(M, "moon", "frost", "Winter Moon", { "waves", 40 })
weapon(M, "prism", "frost", "Glacier Staff", { "wins", 3 })
weapon(M, "trident", "ocean", "Stormcaller", { "bosses", 8 })
weapon(M, "brazier", "void", "Void Lantern", { "maps", 7 })
weapon(M, "moon", "gold", "Golden Moon", { "bestEndless", 20 })
weapon(M, "orb", "venom", "Witch Eye", 250)
weapon(M, "moon", "rose", "Rose Moon", 350)
weapon(M, "trident", "blood", "Demon Fork", 600)
weapon(M, "brazier", "ghost", "Ghost Lantern", 700)
weapon(M, "prism", "obsidian", "Night Prism", 900)

armor(P, "frost", { "plume" }, "Silver Order", { "waves", 25 })
armor(P, "blood", { "cape" }, "Red Crusade", { "wins", 5 })
armor(P, "gold", { "crown", "cape" }, "Sun King", { "maps", 10 })
armor(P, "holy", { "halo", "wings" }, "Archangel", { "bestEndless", 15 })
armor(P, "jade", { "cape" }, "Jade Sentinel", 300)
armor(P, "rose", { "plume" }, "Rose Knight", 400)
armor(P, "obsidian", { "horns", "cape" }, "Fallen Paladin", 800)

armor(M, "ember", {}, "Pyromancer", { "waves", 25 })
armor(M, "frost", { "spikes" }, "Cryomancer", { "wins", 5 })
armor(M, "gold", { "cape" }, "Royal Magister", { "maps", 10 })
armor(M, "galaxy", { "halo", "cape" }, "Astronomer", { "bestEndless", 15 })
armor(M, "venom", { "cape" }, "Swamp Witch", 300)
armor(M, "rose", {}, "Rose Enchanter", 400)
armor(M, "void", { "wings" }, "Void Magus", 900)

return Looks
