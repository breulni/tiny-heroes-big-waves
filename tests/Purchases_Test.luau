local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Purchases = require(Server.Purchases)
local PlayerData = require(Server.PlayerData)
local Products = require(Shared.config.Products)
local Skins = require(Shared.config.Skins)

local function player(stars)
	local data = PlayerData.template()
	data.stars = stars or 0
	return data
end
local function flags(extra)
	local list = { doubleStars = false, teamSlot = false }
	for key, value in extra or {} do
		list[key] = value
	end
	return list
end
local function ownedIn(data, key)
	local product = Products.defs[key]
	if product.flag == "teamSlot" then
		return data.extraTeamSlot
	end
	if product.grant.premiumPass then
		return data.pass.premium
	end
	return data.skins[product.grant.skin] == true
end

return function(t)
	local expect = t.expect

	t.test("get only knows real keys", function()
		for _, bad in { "nope", "", "stars1", 1, true, {} } do
			expect.equal(Purchases.get(bad), nil)
		end
		expect.equal(Purchases.get(nil), nil)
		expect.equal(Purchases.get("Stars1"), Products.defs.Stars1)
	end)
	t.test("every product grants exactly what it says", function()
		for _, key in Products.ORDER do
			local grant = Products.defs[key].grant
			if grant then
				local data = player(5)
				expect.truthy(Purchases.grantReceipt(data, "r1", key))
				expect.equal(data.stars, 5 + (grant.stars or 0))
				expect.equal(data.rerollTokens, grant.rerollTokens or 0)
				expect.equal(data.pass.premium, grant.premiumPass == true)
				expect.equal(data.skins[grant.skin or "none"], grant.skin and true)
				if grant.premiumPass or grant.skin then
					expect.truthy(Purchases.isOwned(data, flags(), key))
				end
			end
		end
		expect.equal(Products.defs.Stars1.grant.stars, 250)
		expect.equal(Products.defs.Stars2.grant.stars, 850)
		expect.equal(Products.defs.Stars3.grant.stars, 3200)
	end)
	t.test("every shop skin is sold and no pass skin is", function()
		for _, id in Skins.ORDER do
			expect.equal(Products.defs["Skin_" .. id] ~= nil, Skins.defs[id].source == "shop")
		end
	end)
	t.test("a receipt is granted once, also when it arrives again later", function()
		local data = player()
		expect.truthy(Purchases.grantReceipt(data, "a", "Stars1"))
		expect.falsy(Purchases.grantReceipt(data, "a", "Stars1"))
		expect.truthy(Purchases.grantReceipt(data, "b", "Stars1"))
		expect.falsy(Purchases.grantReceipt(data, "a", "Stars1"))
		expect.equal(data.stars, 500)
		expect.equal(#data.receipts, 2)
	end)
	t.test("the receipt list is capped and keeps the newest", function()
		local data = player()
		for i = 1, 250 do
			Purchases.grantReceipt(data, "r" .. i, "Reroll")
		end
		expect.equal(data.rerollTokens, 250)
		expect.equal(#data.receipts, 100)
		expect.equal(data.receipts[1], "r151")
		expect.equal(data.receipts[100], "r250")
		expect.falsy(Purchases.grantReceipt(data, "r200", "Reroll"))
	end)
	t.test("paying again for something owned gives stars instead of nothing", function()
		for _, key in { "PremiumPass", "Skin_BramChocolate", "Skin_CrystalRuby" } do
			local data = player()
			Purchases.grantReceipt(data, "a", key)
			expect.equal(data.stars, 0)
			expect.truthy(Purchases.grantReceipt(data, "b", key))
			expect.truthy(data.stars > 0)
			expect.truthy(ownedIn(data, key))
			local once = data.stars
			expect.falsy(Purchases.grantReceipt(data, "b", key))
			expect.equal(data.stars, once)
		end
	end)
	t.test("passes count as owned through their flag", function()
		local data = player()
		expect.falsy(Purchases.isOwned(data, flags(), "DoubleStars"))
		expect.truthy(Purchases.isOwned(data, flags({ doubleStars = true }), "DoubleStars"))
		expect.falsy(Purchases.isOwned(data, flags(), "TeamSlot"))
		expect.truthy(Purchases.isOwned(data, flags({ teamSlot = true }), "TeamSlot"))
		data.extraTeamSlot = true
		expect.truthy(Purchases.isOwned(data, flags(), "TeamSlot"))
		expect.falsy(Purchases.isOwned(data, flags(), "Stars1"))
		expect.falsy(Purchases.isOwned(data, flags(), "nope"))
	end)
	t.test("every star price item: refused one star short, bought once for the exact price", function()
		local count = 0
		for _, key in Products.ORDER do
			local price = Products.defs[key].starPrice
			if price then
				count += 1
				local data = player(price - 1)
				expect.falsy(Purchases.buyWithStars(data, flags(), key))
				expect.equal(data.stars, price - 1)
				expect.falsy(ownedIn(data, key))
				data.stars = price
				expect.truthy(Purchases.buyWithStars(data, flags(), key))
				expect.equal(data.stars, 0)
				expect.truthy(ownedIn(data, key))
				data.stars = price
				expect.falsy(Purchases.buyWithStars(data, flags(), key))
				expect.equal(data.stars, price)
			end
		end
		expect.equal(count, 13) -- team slot, premium pass and 11 shop skins
	end)
	t.test("a team slot from the game pass is not sold again for stars", function()
		local data = player(1000)
		expect.falsy(Purchases.buyWithStars(data, flags({ teamSlot = true }), "TeamSlot"))
		expect.equal(data.stars, 1000)
	end)
	t.test("unknown keys, Robux only items and wrong types buy nothing", function()
		local data = player(1e6)
		local bad = {
			"Stars1",
			"Stars2",
			"Stars3",
			"Reroll",
			"DoubleStars",
			"Skin_BramGalaxy",
			"Skin_",
			"nope",
			"",
			1,
			0 / 0,
			true,
			{},
		}
		for _, key in bad do
			expect.falsy(Purchases.buyWithStars(data, flags(), key))
		end
		expect.falsy(Purchases.buyWithStars(data, flags(), nil))
		expect.equal(data.stars, 1e6)
		expect.equal(data.rerollTokens, 0)
		expect.equal(next(data.skins), nil)
	end)
end
