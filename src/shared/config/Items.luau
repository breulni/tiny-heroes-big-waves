-- Gear that is won in battle, never sold. A second copy of an item makes it a level higher.
--   mod = bonus at level 1 (see Build); every level adds a quarter of it
--   weapon and armor also change how the hero looks, unless a look from the wardrobe goes over it
local Items = { ORDER = {}, defs = {} }

Items.SLOTS = { "weapon", "armor", "amulet" }
Items.MAX_LEVEL = 5
Items.PER_LEVEL = 0.25
Items.RARITIES = { "common", "rare", "epic", "legendary" }
-- Chance per rarity in percent, in the order of RARITIES.
Items.CHANCES = {
	Normal = { 70, 25, 5, 0 },
	Hard = { 45, 35, 17, 3 },
	Nightmare = { 25, 38, 27, 10 },
}
Items.SPARE_STARS = { common = 10, rare = 20, epic = 40, legendary = 80 } -- for a copy of an item at its top level
Items.ENDLESS_WAVES = 10 -- endless gives an item for every so many waves

local function add(classId, slot, rarity, name, mod, look)
	local id = `Gear_{if classId then classId .. "_" else ""}{string.gsub(name, "[^%a]", "")}`
	local def = { name = name, class = classId, slot = slot, rarity = rarity, mod = mod }
	for key, value in look or {} do
		def[key] = value
	end
	Items.defs[id] = def
	table.insert(Items.ORDER, id)
end

local function weapon(classId, rarity, name, shape, finish, mod)
	add(classId, "weapon", rarity, name, mod, { shape = shape, finish = finish })
end
local function armor(classId, rarity, name, finish, extras, mod)
	add(classId, "armor", rarity, name, mod, { finish = finish, extras = extras })
end
local function amulet(rarity, name, color, mod)
	add(nil, "amulet", rarity, name, mod, { color = color })
end
local rgb = Color3.fromRGB

weapon("Warrior", "common", "Soldier's Blade", "longsword", "steel", { power = 0.04 })
weapon("Warrior", "rare", "Raider's Axe", "axe", "ember", { power = 0.05, radius = 0.04 })
weapon("Warrior", "epic", "Titan Hammer", "hammer", "storm", { power = 0.07, heavy = 0.06 })
weapon("Warrior", "legendary", "Worldsplitter", "greatsword", "obsidian", { power = 0.1, skillPower = 0.08 })
armor("Warrior", "common", "Soldier's Plate", "steel", {}, { health = 0.06 })
armor("Warrior", "rare", "Raider's Plate", "blood", { "cape" }, { health = 0.07, speed = 0.02 })
armor("Warrior", "epic", "Titan Plate", "royal", { "plume", "spikes" }, { health = 0.1, armor = 0.03 })
armor(
	"Warrior",
	"legendary",
	"Worldbreaker Plate",
	"obsidian",
	{ "horns", "wings" },
	{ health = 0.12, armor = 0.05 }
)

weapon("Paladin", "common", "Squire's Mace", "mace", "steel", { power = 0.04 })
weapon("Paladin", "rare", "Oathkeeper", "longsword", "royal", { power = 0.04, auraRadius = 0.05 })
weapon("Paladin", "epic", "Dawnhammer", "hammer", "sun", { power = 0.06, aura = 0.01 })
weapon("Paladin", "legendary", "Hand of Light", "mace", "gold", { power = 0.08, aura = 0.02 })
armor("Paladin", "common", "Squire's Plate", "steel", {}, { health = 0.06 })
armor("Paladin", "rare", "Oathkeeper Plate", "royal", { "cape" }, { health = 0.07, regen = 0.1 })
armor("Paladin", "epic", "Dawnguard Plate", "sun", { "plume" }, { health = 0.1, armor = 0.03 })
armor("Paladin", "legendary", "Plate of Light", "gold", { "halo", "wings" }, { health = 0.12, armor = 0.05 })

weapon("Mage", "common", "Apprentice Staff", "orb", "ocean", { power = 0.04 })
weapon("Mage", "rare", "Ember Staff", "brazier", "ember", { power = 0.05, radius = 0.04 })
weapon("Mage", "epic", "Moon Staff", "moon", "storm", { power = 0.07, cooldown = 0.03 })
weapon("Mage", "legendary", "Staff of Falling Stars", "prism", "galaxy", { power = 0.1, skillPower = 0.08 })
armor("Mage", "common", "Apprentice Robe", "ocean", {}, { health = 0.06 })
armor("Mage", "rare", "Ember Robe", "ember", {}, { health = 0.07, speed = 0.02 })
armor("Mage", "epic", "Moon Robe", "storm", { "halo" }, { health = 0.1, reach = 0.02 })
armor("Mage", "legendary", "Robe of Falling Stars", "galaxy", { "wings" }, { health = 0.12, cooldown = 0.04 })

weapon("Ranger", "common", "Scout's Bow", "longbow", "jade", { power = 0.04 })
weapon("Ranger", "rare", "Thornwood Bow", "thorn", "venom", { power = 0.05, reach = 0.02 })
weapon("Ranger", "epic", "Falcon Bow", "winged", "storm", { power = 0.07, heavy = 0.06 })
weapon("Ranger", "legendary", "Skypiercer", "warbow", "sun", { power = 0.1, skillPower = 0.08 })
armor("Ranger", "common", "Scout's Leather", "jade", {}, { health = 0.06 })
armor("Ranger", "rare", "Thornwood Leather", "venom", { "cape" }, { health = 0.07, speed = 0.02 })
armor("Ranger", "epic", "Falcon Leather", "storm", { "plume" }, { health = 0.1, armor = 0.03 })
armor("Ranger", "legendary", "Skypiercer Leather", "sun", { "wings" }, { health = 0.12, speed = 0.04 })

amulet("common", "Wolf Tooth", rgb(226, 214, 188), { heavy = 0.05 })
amulet("common", "Healing Leaf", rgb(110, 230, 100), { regen = 0.15 })
amulet("rare", "Hourglass Charm", rgb(255, 206, 90), { cooldown = 0.04 })
amulet("rare", "Stone Heart", rgb(140, 150, 170), { armor = 0.04 })
amulet("epic", "Dragon Eye", rgb(255, 90, 50), { boss = 0.08, power = 0.02 })
amulet(
	"legendary",
	"Star of the Gate",
	rgb(150, 120, 255),
	{ power = 0.05, skillPower = 0.08, cooldown = 0.04 }
)

return Items
