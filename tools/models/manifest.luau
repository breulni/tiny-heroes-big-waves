-- Everything that is generated as a textured mesh. tools/models/generate.luau turns each entry into an uploaded
-- mesh and stores the ids in meshes.json; tools/models/build.luau turns those into assets/Models.rbxm.
-- { prompt, size {x, y, z}, triangles, parts (nil = one piece) }
local HERO = ", dark heroic fantasy game character, stylized realistic, hand painted texture, strong silhouette, "
	.. "determined and dangerous, full body, standing upright, feet on the ground, facing forward"
local MONSTER =
	", dark fantasy game monster, stylized realistic, hand painted texture, strong silhouette, menacing, full body"
local PROP = ", dark fantasy game environment prop, stylized realistic, hand painted texture"

local list = {}

local function hero(id, weapon, forms)
	for form, text in forms do
		list[`hero/{id}/{form}`] = {
			text .. HERO,
			{ 4.5 + form * 0.4, 6.5, 4 },
			if form == 4 then 7000 else 5000,
			{ "body", weapon },
		}
	end
end

hero("BakerBram", "right arm with weapon", {
	"Burly bearded fire baker warrior, rolled sleeves, scorched leather apron, orange scarf, right hand holding a long iron oven peel like a polearm",
	"Burly bearded fire baker warrior, black iron chest plate over a scorched apron, glowing coals in a belt furnace, right hand holding a heavy iron oven peel polearm with glowing hot blade",
	"Huge bearded fire warlord, heavy black iron plate armor with a glowing orange furnace grate in the chest, burning coals on the shoulder plates, horned iron helmet, right hand holding a long flaming iron war spade",
	"Colossal furnace golem titan, entire body is a black iron furnace with a big glowing fire grate in the chest, molten orange cracks in arms and legs, flames burning on the shoulders and head, right hand holding a massive molten war hammer",
})
hero("FisherFinn", "right arm with harpoon", {
	"Rugged deep sea harpooner, teal hooded oilskin coat, rope around the shoulder, stubble beard, right hand holding a long barbed harpoon",
	"Rugged deep sea hunter, teal hooded coat with bronze shoulder armor, fish bone trophies, right hand holding a big barbed bronze harpoon with a chain",
	"Bearded leviathan hunter, human warrior in heavy dark teal scale armor, big bronze diving shoulder plates, fur collar, chains across the chest, right hand holding a giant glowing cyan harpoon",
	"Lord of the abyss, towering warrior in black and teal coral armor, crown of deep sea spines, tentacle cape, glowing cyan eyes, right hand holding a gigantic trident harpoon",
})
hero("BeeKeeperBea", "right arm with staff", {
	"Fierce woman swarm hunter, black and amber leather armor, beekeeper veil hood, honeycomb shoulder guard, right hand holding a staff topped with a small wasp nest",
	"Fierce woman swarm caller, black and amber chitin armor, half mask, honeycomb plates, right hand holding a staff topped with a glowing hive",
	"Hive warlord woman in sharp black and gold insect chitin armor, wasp helmet with mandibles, translucent wings folded like a cape, right hand holding a spear staff with a glowing amber hive",
	"Queen of venom, towering insect empress warrior in ornate black and gold chitin armor, huge translucent wasp wings spread, spiked crown helmet, glowing amber eyes, right hand holding a giant stinger scepter",
})
hero("BlacksmithBerta", "right arm with hammer", {
	"Strong woman blacksmith warrior, short red braid, leather apron over chain mail, one steel shoulder plate, right hand holding a heavy forge hammer",
	"Strong woman forge guard, dark steel breastplate, red braid, open faced helmet, leather apron, right hand holding a big war hammer",
	"Siege smith knight woman, full dark steel plate armor with glowing ember cracks, closed visor helmet with small horns, right hand holding a huge square war hammer",
	"Iron colossus knight, gigantic black steel plate armor with molten glowing seams, great curved horns on the helmet, ember eyes, right hand holding an enormous molten war hammer",
})
hero("GardenerGwen", "right arm with staff", {
	"Forest scout woman, dark green hooded cloak, vines around the arms, thorn bracers, right hand holding a twisted wooden staff",
	"Briar witch woman, dark green cloak, crown of thorns, purple flowers, thorn armor on the shoulders, right hand holding a twisted thorn staff with a glowing green seed",
	"Rootbinder sorceress in living bark armor, antlers of thorns, purple and green glow, cloak of leaves, right hand holding a large twisted root staff with a glowing green gem",
	"Wrath of the wild, towering ancient forest queen of bark and thorns, huge branching antlers, glowing green eyes and heart, cape of roots, right hand holding a gigantic living root scythe",
})
hero("PiratePip", "right arm with cannon", {
	"Grim pirate gunner, navy blue long coat, bandana, eye patch, bullet belt, right arm holding a heavy hand cannon pointed forward",
	"Grim pirate cannoneer, navy coat with brass armor plates, tricorne hat, eye patch, right arm holding a large brass hand cannon pointed forward",
	"Dread pirate captain, black and gold long coat, skull tricorne hat, brass armor, glowing green lantern on the belt, right arm carrying a huge ornate cannon pointed forward",
	"Terror of the tides, towering undead pirate admiral, black gold armor coat, giant skull tricorne hat, glowing green eyes, anchor on the back, right arm replaced by an enormous dragon headed cannon pointed forward",
})
hero("WizardWisp", "right arm with staff", {
	"Young storm mage, dark blue hooded robe, silver belt, face in shadow with glowing cyan eyes, right hand holding a staff with a small lightning crystal",
	"Stormbound mage, dark blue hooded robe with glowing cyan runes, silver shoulder armor, face in shadow with glowing eyes, right hand holding a tall staff with a crackling crystal",
	"Thunder lord battle mage, dark blue and silver armor robe, winged silver helmet, glowing cyan runes, long torn cape, right hand holding a big lightning spear staff",
	"Living storm titan mage, floating armor of silver plates around a body of dark storm cloud and cyan lightning, crown of lightning bolts, right hand holding an enormous lightning staff",
})

local function dragon(form, size, text)
	list[`hero/DragonPupDodo/{form}`] = {
		text
			.. ", dark heroic fantasy dragon, stylized realistic, hand painted texture, strong silhouette, facing forward, four legs on the ground, full body",
		size,
		if form == 4 then 7000 else 5000,
		{ "body", "left wing", "right wing" },
	}
end
dragon(
	1,
	{ 6, 4.5, 6 },
	"Young fierce crimson dragon hatchling with ember eyes, small horns, wings half spread"
)
dragon(2, { 8, 5.5, 7 }, "Crimson flame drake with sharp black horns, glowing throat, wings spread")
dragon(
	3,
	{ 9, 6, 8 },
	"Armored crimson war drake with black iron armor plates, big horns, molten cracks in the scales, wings spread"
)
dragon(
	4,
	{ 11, 7.5, 9 },
	"Gigantic black and crimson elder dragon tyrant, crown of horns, molten glowing chest and cracks, enormous wings spread"
)

local WALK = { "body", "left leg", "right leg" }
local function monster(id, size, triangles, parts, text)
	list[`monster/{id}`] = { text .. MONSTER, size, triangles, parts }
end

monster(
	"Blobbin",
	{ 4, 4, 3.5 },
	2500,
	WALK,
	"Rotting village zombie ghoul, hunched, long claws, exposed ribs, glowing green eyes, torn rags, walking pose"
)
monster(
	"Scamper",
	{ 3, 3, 5.5 },
	2500,
	nil,
	"Dark grey night wolf running on four legs, glowing amber eyes, thick shaggy mane, bushy tail"
)
monster(
	"Stumpling",
	{ 5, 5, 4 },
	3000,
	WALK,
	"Hulking walking dead tree brute, thick bark armor, huge fists, jagged branches on the back, glowing orange eyes, legs apart"
)
monster(
	"Grumblestump",
	{ 6, 6, 5 },
	6000,
	{ "body", "right arm with club", "left leg", "right leg" },
	"Terrifying giant made of a dead charred black oak tree, hunched broad body of cracked dark bark with thick roots, long heavy arms with root claws, crown of jagged bare black branches like antlers, skull-like face with hollow glowing green eyes and a jagged glowing maw, dark grey and black wood, a little dark moss, right hand holding a massive stone maul, legs apart, dark fantasy boss"
)
monster(
	"KingMossback",
	{ 8, 8, 7 },
	8000,
	{ "body", "left arm", "right arm", "left leg", "right leg" },
	"Colossal ancient swamp demon giant overgrown with moss and gravestones on its back, giant maw full of teeth, antler crown, glowing green eyes, huge claws, legs apart"
)

monster(
	"SnowLump",
	{ 4, 4, 3.5 },
	2500,
	WALK,
	"Frozen undead ghoul with blue skin, ice spikes growing from the back, glowing pale blue eyes, long ice claws, walking pose"
)
monster(
	"SkaterCrab",
	{ 5, 3, 4 },
	2500,
	nil,
	"Armored razor crab with blade claws, dark blue spiked shell with ice, glowing eyes"
)
monster(
	"IceBrute",
	{ 5, 5, 4 },
	3000,
	WALK,
	"Hulking ice golem brute of jagged blue ice and dark rock, glowing cyan core, huge fists, legs apart"
)
monster(
	"WalrusWarden",
	{ 6.5, 6, 5 },
	6000,
	{ "body", "right arm with anchor", "left leg", "right leg" },
	"Big stout walrus captain with long tusks, thick blue coat, round iron shoulder plates, right hand holding a ship anchor, legs apart"
)
monster(
	"FrozenAdmiral",
	{ 7, 8, 6 },
	8000,
	{ "body", "right arm with sword", "left leg", "right leg" },
	"Drowned undead ghost admiral giant, frozen barnacle armor coat, tentacle beard, tricorne hat with icicles, glowing cyan eyes, right hand holding a giant ice sabre, legs apart"
)

monster(
	"CinderBug",
	{ 4, 4, 3.5 },
	2500,
	WALK,
	"Small fire imp demon with charred black skin, glowing lava cracks, horns, burning claws, walking pose"
)
monster(
	"MagmaShell",
	{ 5, 4, 5 },
	3000,
	nil,
	"Large tortoise with a volcanic rock shell, glowing orange lava lines between the rock plates, sturdy legs"
)
monster(
	"AshBat",
	{ 7, 4, 3 },
	2500,
	{ "body", "left wing", "right wing" },
	"Ash wraith bat demon flying, torn burning wings spread wide, skull face with glowing orange eyes, smoky lower body"
)
monster(
	"LavaGolem",
	{ 6.5, 6.5, 5 },
	6000,
	{ "body", "left arm", "right arm", "left leg", "right leg" },
	"Giant magma colossus of black basalt rock with glowing lava seams, enormous fists, burning head, legs apart"
)
monster(
	"QueenIgnara",
	{ 7.5, 8, 6 },
	8000,
	{ "body", "right arm with weapon", "left leg", "right leg" },
	"Demon queen of ash giantess, black obsidian armor with glowing lava seams, crown of burning horns, molten cape, glowing eyes, right hand holding a huge flaming obsidian greatsword, legs apart"
)

monster(
	"Husk",
	{ 4, 4.5, 3.5 },
	2500,
	WALK,
	"Undead skeleton soldier with broken royal armor, torn purple tabard, rusty sword, glowing violet eyes, walking pose"
)
monster(
	"Gravehound",
	{ 3, 3.2, 5.5 },
	2500,
	nil,
	"Undead skeletal hound running on four legs, exposed bones, violet ghost fire along the spine, glowing eyes"
)
monster(
	"FallenKnight",
	{ 5, 5.5, 4 },
	3500,
	WALK,
	"Heavy cursed black knight with a tower shield and mace, violet glow in the visor, torn cape, legs apart"
)
monster(
	"Siegebreaker",
	{ 7, 6.5, 6 },
	6000,
	{ "body", "right arm with weapon", "left leg", "right leg" },
	"Giant undead ogre siege breaker with castle rubble armor, chains, iron mask, violet glowing eyes, right hand holding a battering ram club, legs apart"
)
monster(
	"CrownlessTyrant",
	{ 8, 9, 7 },
	8000,
	{ "body", "right arm with sword", "left leg", "right leg" },
	"Towering cursed skeletal king tyrant in ruined black and gold armor, a broken crown floating shattered above the skull, violet soul fire, long torn royal cape, right hand holding a colossal greatsword, legs apart"
)

monster(
	"Drowner",
	{ 4, 4.2, 3.5 },
	2500,
	WALK,
	"Drowned swamp zombie, bloated grey green skin, hanging water weeds, rusted chain around the neck, glowing pale green eyes, reaching claws, walking pose"
)
monster(
	"MarshLeaper",
	{ 3.4, 3, 5 },
	2500,
	nil,
	"Monstrous predatory swamp toad lizard on four legs, spiked back, huge jaws with needle teeth, glowing yellow eyes, dark green wet skin"
)
monster(
	"BogBrute",
	{ 5.5, 5.5, 4.5 },
	3500,
	WALK,
	"Huge bog golem brute made of black mud, tangled roots and mossy stones, sunken glowing green eyes, enormous arms, legs apart"
)
monster(
	"MireHydra",
	{ 8, 7, 9 },
	6500,
	nil,
	"Giant three headed swamp hydra, long necks with open fanged jaws, dark green scales, spiked spine, glowing toxic green throats, thick clawed legs"
)
monster(
	"MotherMorgath",
	{ 8, 9, 7 },
	8000,
	{ "body", "right arm with staff", "left leg", "right leg" },
	"Towering ancient swamp witch queen, antlered skull mask, robe of black roots and hanging moss, glowing green eyes and lanterns, right hand holding a huge twisted wooden staff with a green flame, legs apart"
)
monster(
	"SandWight",
	{ 4, 4.5, 3.5 },
	2500,
	WALK,
	"Ancient desert mummy warrior, torn sand colored wrappings, bronze collar, curved bronze sword, glowing golden eyes, walking pose"
)
monster(
	"ScarabSwarm",
	{ 4.5, 2.5, 4 },
	2500,
	nil,
	"Giant flying armored scarab beetle, dark bronze and turquoise shell, open wings spread wide, sharp mandibles, glowing orange eyes"
)
monster(
	"TombGuard",
	{ 5, 6, 4 },
	3500,
	WALK,
	"Massive tomb guardian statue warrior of dark sandstone and gold plates, tall crested helmet, tower shield and spear, glowing golden eye slits, legs apart"
)
monster(
	"JackalColossus",
	{ 7, 8, 6 },
	6500,
	{ "body", "right arm with weapon", "left leg", "right leg" },
	"Gigantic black obsidian war statue with a horned beast head, cracked golden inlays glowing with sunlight, broad armored shoulders, right hand holding a huge golden halberd, legs apart"
)
monster(
	"Akhemar",
	{ 8, 9.5, 7 },
	8000,
	{ "body", "right arm with staff", "left leg", "right leg" },
	"Towering undead desert sun king, golden skull mask with a burning sun disc behind the head, black and gold armor over ancient wrappings, long torn crimson cape, right hand holding a colossal golden sun scepter, legs apart"
)
monster(
	"Voidspawn",
	{ 4, 4, 3.6 },
	2500,
	WALK,
	"Alien void demon creature, black glossy chitin, glowing cyan cracks, no eyes, wide jagged mouth, long scythe arms, walking pose"
)
monster(
	"RiftStalker",
	{ 3.4, 3.4, 5.8 },
	2500,
	nil,
	"Sleek black void panther beast running on four legs, blade like spines, glowing cyan and magenta cracks, long whip tail"
)
monster(
	"Juggernaut",
	{ 5.5, 6, 4.5 },
	3500,
	WALK,
	"Massive void juggernaut in thick black crystal armor, glowing cyan core in the chest, giant gauntlets, horned helmet, legs apart"
)
monster(
	"AbyssHerald",
	{ 8, 8, 7 },
	6500,
	{ "body", "right arm with weapon", "left leg", "right leg" },
	"Giant abyss demon herald with four curved horns, black stone skin with glowing cyan runes, tattered wings, right hand holding a massive crystal great axe, legs apart"
)
monster(
	"Vorathos",
	{ 9, 10, 8 },
	8000,
	{ "body", "right arm with sword", "left leg", "right leg" },
	"Colossal demon god of the void, crown of long black horns, body of cracked obsidian with a blazing cyan and crimson star in the chest, enormous torn wings, right hand holding a gigantic black flaming sword, legs apart, final boss"
)

local function prop(id, size, triangles, text, parts)
	list[`prop/{id}`] = { text .. PROP, size, triangles, parts }
end

-- landmarks
prop(
	"Crystal",
	{ 9, 13, 9 },
	5000,
	"Giant glowing cyan magic crystal floating above a round gothic stone altar with gold trim and four small crystal pillars",
	{ "altar", "crystal" }
)
prop(
	"Gate",
	{ 18, 16, 7 },
	5000,
	"Huge evil stone gateway arch with a giant horned demon skull on top, spikes and chains, open doorway in the middle, front view"
)
prop(
	"BrokenGate",
	{ 18, 13, 7 },
	4000,
	"Sealed ancient stone gateway blocked with a wall of cracked boulders and iron chains, glowing cracks"
)
prop("Brazier", { 3, 5, 3 }, 1200, "Tall black iron brazier on three legs with burning coals")
prop(
	"Banner",
	{ 3, 9, 1.5 },
	1000,
	"Tall iron pole with a torn dark red war banner with a gold crystal emblem"
)
prop(
	"Statue",
	{ 7, 14, 7 },
	4000,
	"Ancient stone statue of a hooded knight leaning on a greatsword on a square pedestal, cracked and mossy"
)
-- Duskfall Village
prop(
	"House1",
	{ 16, 16, 14 },
	4000,
	"Abandoned medieval half timbered house with a crooked dark roof, broken windows with warm orange light, isometric building"
)
prop(
	"House2",
	{ 18, 12, 14 },
	4000,
	"Burned ruined medieval village house, collapsed roof with charred beams, stone walls, isometric building"
)
prop(
	"Tower",
	{ 10, 24, 10 },
	4000,
	"Medieval village stone watchtower with wooden top platform and torch, crooked"
)
prop("Windmill", { 16, 24, 14 }, 4500, "Old broken gothic windmill with torn sails, dark wood and stone")
prop(
	"DeadTree",
	{ 10, 14, 10 },
	4000,
	"Leafless old tree, thick crooked trunk splitting into many bare thin branches, dark brown bark"
)
prop("DarkPine", { 7, 15, 7 }, 1500, "Tall dark green pine tree, moody, dense")
prop(
	"DarkOak",
	{ 11, 13, 11 },
	4000,
	"Old oak tree with a thick trunk and a full round crown of dark rust red autumn leaves"
)
prop("Graves", { 8, 4, 5 }, 1500, "Group of three crooked gothic gravestones with moss and candles")
prop("Cart", { 8, 5, 6 }, 1800, "Broken wooden medieval cart with barrels and a snapped wheel")
prop("Rocks", { 8, 5, 7 }, 900, "Cluster of dark mossy boulders")
prop("Fence", { 9, 4, 1.5 }, 800, "Broken wooden palisade fence section with sharpened stakes")
-- Frostbreak Harbor
prop(
	"Shipwreck",
	{ 32, 24, 14 },
	6000,
	"Wrecked medieval sailing ship frozen in ice, broken masts, torn sails, icicles"
)
prop(
	"Lighthouse",
	{ 12, 30, 12 },
	4000,
	"Old stone lighthouse covered with ice and snow, glowing warm lamp on top"
)
prop(
	"HarborHouse",
	{ 16, 14, 13 },
	4000,
	"Norse wooden harbor house with dragon head gables, snow on the roof, warm light in the windows"
)
prop("SnowPine", { 7, 14, 7 }, 1500, "Tall pine tree heavily covered in snow")
prop("IceSpikes", { 9, 11, 8 }, 900, "Cluster of tall sharp blue ice crystals")
prop("SnowRocks", { 8, 5, 7 }, 900, "Cluster of dark boulders covered with snow")
prop("WhaleBones", { 18, 10, 9 }, 2500, "Giant whale skeleton rib cage and skull half buried in snow")
prop("Barrels", { 6, 4, 5 }, 1500, "Harbor cargo pile, frosted barrels, crates and rope")
-- Dragonfire Pass
prop(
	"DragonSkull",
	{ 16, 11, 18 },
	4500,
	"Gigantic horned dragon skull lying on the ground, old bone, scorched"
)
prop(
	"DragonRibs",
	{ 20, 13, 11 },
	3000,
	"Row of giant curved bleached rib bones rising from black volcanic ground, with a spine between them"
)
prop(
	"ObsidianSpire",
	{ 9, 16, 9 },
	1200,
	"Tall jagged black obsidian rock spires with glowing orange lava cracks"
)
prop("LavaRocks", { 8, 5, 7 }, 900, "Cluster of black volcanic boulders with glowing lava cracks")
prop("BurntTree", { 8, 12, 8 }, 1500, "Charred black burnt tree with glowing ember cracks, bare branches")
prop(
	"ForgeTower",
	{ 14, 24, 14 },
	4500,
	"Evil black iron and basalt forge tower with chimneys and glowing furnace mouth, spikes"
)
prop(
	"Volcano",
	{ 90, 50, 90 },
	4000,
	"Natural jagged black mountain with a wide sloping base and a cracked open peak, bright orange lava rivers flowing down on all sides"
)
-- The Shattered Crown
prop(
	"CastleRuin",
	{ 34, 28, 16 },
	6000,
	"Ruined gothic cathedral wall of dark grey weathered stone, two collapsed towers, empty pointed arch windows, rubble at the base"
)
prop(
	"BrokenTower",
	{ 12, 24, 12 },
	3500,
	"Broken gothic castle tower, top half shattered, floating stone fragments, violet glow in the windows"
)
prop("RuinArch", { 14, 14, 5 }, 2500, "Broken gothic stone arch ruin with carved columns")
prop(
	"Throne",
	{ 14, 20, 12 },
	4500,
	"Gigantic cracked black stone throne with golden crown shards and swords stuck in it, steps in front"
)
prop(
	"KingStatue",
	{ 16, 10, 12 },
	4000,
	"Giant fallen stone king statue head with a broken crown lying on the ground, half buried"
)
prop("Pillar", { 4, 12, 4 }, 900, "Broken gothic stone pillar")
prop("Rubble", { 8, 4, 7 }, 900, "Pile of broken gothic castle stone blocks with a snapped sword")
prop("SoulTree", { 10, 14, 10 }, 2000, "Twisted dead tree with glowing violet leaves like flames")
-- Blackwater Mire
prop(
	"SunkenTemple",
	{ 40, 24, 26 },
	6000,
	"Huge ancient half sunken stone temple covered with moss and vines, broken columns, dark doorway with green glow, carved serpent heads"
)
prop(
	"SwampTree",
	{ 12, 17, 12 },
	2000,
	"Old dead mangrove tree with high twisted roots and long hanging moss, dark bark"
)
prop(
	"WitchHut",
	{ 11, 15, 11 },
	3000,
	"Crooked witch hut on tall wooden stilts, thatched roof, glowing green windows, hanging skulls and lanterns"
)
prop(
	"SerpentIdol",
	{ 7, 13, 7 },
	2200,
	"Tall mossy stone serpent idol statue with glowing green eyes, cracked pedestal"
)
prop("Mushrooms", { 6, 6, 6 }, 1200, "Cluster of tall eerie swamp mushrooms with softly glowing teal caps")
prop("SwampRocks", { 8, 5, 7 }, 900, "Cluster of dark wet boulders covered in moss and roots")
prop("Rowboat", { 5, 4, 10 }, 1200, "Rotten sunken wooden rowboat with a broken oar and a lantern")
prop(
	"Totem",
	{ 3, 9, 3 },
	1200,
	"Tall wooden tribal swamp totem pole with animal skulls, rope and green candles"
)
-- Tombs of the Sun Kings
prop(
	"Pyramid",
	{ 50, 34, 50 },
	3500,
	"Great ancient stepped desert pyramid of weathered sandstone, golden capstone glowing, stairway and dark entrance in front"
)
prop(
	"SunColossus",
	{ 14, 26, 12 },
	5000,
	"Giant seated ancient desert king statue of weathered sandstone, cracked face, golden sun disc behind the head"
)
prop("Obelisk", { 5, 20, 5 }, 1200, "Tall sandstone obelisk with glowing golden carved glyphs, broken corner")
prop(
	"TombColumn",
	{ 5, 14, 5 },
	1200,
	"Thick ancient desert temple column with carved reliefs and faded paint, broken top"
)
prop(
	"TombRuin",
	{ 20, 13, 9 },
	3000,
	"Ruined sandstone temple wall with two columns, a cracked doorway and carved reliefs, half buried in sand"
)
prop("DeadPalm", { 8, 14, 8 }, 1200, "Dry dying desert palm tree with brown drooping leaves")
prop("SandRocks", { 8, 5, 7 }, 900, "Cluster of wind carved orange sandstone boulders")
prop(
	"Sarcophagus",
	{ 5, 5, 10 },
	2000,
	"Ornate black and gold stone sarcophagus, lid half open, golden light inside"
)
-- The Abyss Gate
prop(
	"RiftGate",
	{ 34, 34, 12 },
	6000,
	"Colossal ring shaped demonic portal of black stone and horns, chains, jagged spikes, glowing cyan runes, empty opening in the middle"
)
prop(
	"VoidSpire",
	{ 12, 30, 12 },
	2500,
	"Tall jagged black obsidian spire tower twisted like a horn, glowing cyan cracks"
)
prop("VoidCrystals", { 9, 10, 8 }, 1000, "Cluster of sharp glowing cyan crystals growing out of black rock")
prop(
	"DemonStatue",
	{ 12, 20, 9 },
	4000,
	"Giant kneeling horned demon statue of cracked black stone holding a burning cyan bowl"
)
prop(
	"RibArch",
	{ 16, 15, 5 },
	1800,
	"Arch made of two gigantic curved black monster ribs rising from the ground"
)
prop("VoidRocks", { 8, 5, 7 }, 900, "Cluster of black jagged rocks with glowing cyan cracks")
prop("SkullPile", { 7, 5, 6 }, 1500, "Pile of ancient giant horned stone skulls, dark, weathered")
prop(
	"ChainPillar",
	{ 5, 16, 5 },
	1500,
	"Black stone pillar wrapped in heavy broken iron chains with cyan runes"
)
-- lobby
prop(
	"Citadel",
	{ 90, 60, 30 },
	8000,
	"Grim gothic fortress of black stone, sharp narrow spires, iron spikes, heavy portcullis gate, small glowing amber windows, weathered and battle scarred"
)
prop(
	"WarTable",
	{ 9, 5, 7 },
	2500,
	"Heavy round wooden war table with a battle map, small figurines, daggers and candles"
)
prop(
	"SummonAltar",
	{ 16, 14, 16 },
	5000,
	"Ancient round summoning altar with tall curved horned stone pillars and a glowing blue magic circle"
)
prop(
	"Merchant",
	{ 12, 11, 9 },
	4000,
	"Dark fantasy merchant tent stall with weapons, potions, chests of gold and purple cloth"
)
prop(
	"Portal",
	{ 16, 18, 6 },
	4500,
	"Tall gothic stone portal arch with golden runes and wolf statues at both sides, open doorway"
)
prop("Chest", { 5, 4, 4 }, 1800, "Ornate black iron and gold treasure chest, closed", { "base", "lid" })
prop("Trophy", { 6, 9, 5 }, 2500, "Stone monument plinth with a golden sword and shield trophy")

return list
