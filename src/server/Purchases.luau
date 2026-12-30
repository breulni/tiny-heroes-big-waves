-- What a purchase gives, for Robux and for stars. Pure rules; Shop.luau talks to MarketplaceService.
local Shared = game:GetService("ReplicatedStorage").Shared
local Products = require(Shared.config.Products)

local Purchases = {}

local MAX_RECEIPTS = 100
-- Buying something twice (two devices, a slow prompt) should never be lost Robux: it becomes stars,
-- at the rate of the smallest star bundle.
local STARS_PER_ROBUX = 2.5

function Purchases.get(key)
	return type(key) == "string" and Products.defs[key] or nil
end

function Purchases.isOwned(data, flags, key)
	local product = Purchases.get(key)
	if not product then
		return false
	end
	if product.flag == "doubleStars" then
		return flags.doubleStars == true
	end
	if product.flag == "teamSlot" then
		return flags.teamSlot == true or data.extraTeamSlot
	end
	if product.grant and product.grant.premiumPass then
		return data.pass.premium
	end
	if product.grant and product.grant.skin then
		return data.skins[product.grant.skin] == true
	end
	return false
end

function Purchases.grant(data, key)
	local grant = Products.defs[key].grant
	if not grant then
		return
	end
	if (grant.premiumPass and data.pass.premium) or (grant.skin and data.skins[grant.skin]) then
		data.stars += math.ceil(Products.defs[key].robux * STARS_PER_ROBUX)
		return
	end
	if grant.stars then
		data.stars += grant.stars
	end
	if grant.rerollTokens then
		data.rerollTokens += grant.rerollTokens
	end
	if grant.premiumPass then
		data.pass.premium = true
	end
	if grant.skin then
		data.skins[grant.skin] = true
	end
end

-- Grants a receipt exactly once. Returns false when it was already handled.
function Purchases.grantReceipt(data, receiptId, key)
	if table.find(data.receipts, receiptId) then
		return false
	end
	Purchases.grant(data, key)
	table.insert(data.receipts, receiptId)
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
	return true
end

function Purchases.buyWithStars(data, flags, key)
	local product = Purchases.get(key)
	if not product or not product.starPrice then
		return false, "That can't be bought with stars."
	end
	if Purchases.isOwned(data, flags, key) then
		return false, "You already own this."
	end
	if data.stars < product.starPrice then
		return false, "Not enough stars."
	end
	data.stars -= product.starPrice
	if product.flag == "teamSlot" then
		data.extraTeamSlot = true
	else
		Purchases.grant(data, key)
	end
	return true
end

return Purchases
