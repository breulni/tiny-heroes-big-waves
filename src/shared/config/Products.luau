-- Everything sold for Robux. The owner creates these in the Creator Dashboard and fills in the ids.
-- id = 0 means "not for sale yet": the shop shows it as coming soon, except in Studio where the
-- purchase is simulated through the same server code path.
-- kind: "product" (developer product) or "pass" (game pass).
-- grant: stars / rerollTokens / premiumPass / skin. Passes set a flag instead.
-- randomItem = true: leads to stars, and stars buy random summons. Hidden and refused for players where paid random items are restricted.
local Products = {
	ORDER = { "Stars1", "Stars2", "Stars3", "Reroll", "DoubleStars", "TeamSlot", "PremiumPass" },
	defs = {
		Stars1 = {
			name = "Handful of Stars",
			kind = "product",
			id = 0,
			robux = 99,
			grant = { stars = 250 },
			randomItem = true,
			text = "250 stars",
		},
		Stars2 = {
			name = "Bag of Stars",
			kind = "product",
			id = 0,
			robux = 299,
			grant = { stars = 850 },
			randomItem = true,
			text = "850 stars",
		},
		Stars3 = {
			name = "Chest of Stars",
			kind = "product",
			id = 0,
			robux = 999,
			grant = { stars = 3200 },
			randomItem = true,
			text = "3200 stars",
		},
		Reroll = {
			name = "Trait Reroll",
			kind = "product",
			id = 0,
			robux = 49,
			grant = { rerollTokens = 1 },
			randomItem = true,
			text = "1 reroll token, or use 25 stars",
		},
		DoubleStars = {
			name = "2x Stars",
			kind = "pass",
			id = 0,
			robux = 299,
			flag = "doubleStars",
			randomItem = true,
			text = "Double stars from every run, forever",
		},
		TeamSlot = {
			name = "Extra Team Slot",
			kind = "pass",
			id = 0,
			robux = 199,
			flag = "teamSlot",
			starPrice = 400,
			text = "Bring 6 defenders instead of 5",
		},
		PremiumPass = {
			name = "Premium Pass",
			kind = "product",
			id = 0,
			robux = 499,
			grant = { premiumPass = true },
			randomItem = true,
			starPrice = 1500,
			text = "Unlocks the premium track this season",
		},
	},
}

-- Skins sold in the shop become products with key "Skin_<skinId>". Fill in their ids here.
Products.SKIN_IDS = {
	BramChocolate = 0,
	FinnCoral = 0,
	BeaMidnight = 0,
	BertaCopper = 0,
	GwenAutumn = 0,
	PipGhost = 0,
	WispSunset = 0,
	DodoFrost = 0,
	CrystalRuby = 0,
	CrystalEmerald = 0,
	CrystalGolden = 0,
}
local Skins = require(script.Parent.Skins)
for _, skinId in Skins.ORDER do
	local skin = Skins.defs[skinId]
	if skin.source == "shop" then
		local key = "Skin_" .. skinId
		Products.defs[key] = {
			name = skin.name,
			kind = "product",
			id = Products.SKIN_IDS[skinId] or 0,
			robux = skin.robux,
			grant = { skin = skinId },
			starPrice = skin.stars,
			text = "Cosmetic skin",
		}
		table.insert(Products.ORDER, key)
	end
end

return Products
