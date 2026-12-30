-- Robux purchases. The client only names a product; prompts, ownership and grants happen here.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Products = require(Shared.config.Products)
local Purchases = require(script.Parent.Purchases)
local Profiles = require(script.Parent.Profiles)
local Analytics = require(script.Parent.Analytics)

local Shop = {}

local keyByProductId = {}
for key, product in Products.defs do
	if product.kind == "product" and product.id > 0 then
		keyByProductId[product.id] = key
	end
end

local function ownsPass(player, passId)
	local ok, owns =
		pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	return ok and owns, ok
end

-- Policy and passes. Until the policy is known the player counts as restricted, the safe side.
function Shop.loadFlags(player: Player)
	for attempt = 1, 3 do
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		local _, flags = Profiles.get(player)
		if not flags then
			return
		end
		if ok then
			flags.randomItemsRestricted = policy.ArePaidRandomItemsRestricted == true
			break
		end
		task.wait(attempt * 2)
	end
	for _, product in Products.defs do
		if product.kind == "pass" and product.id > 0 then
			for attempt = 1, 4 do
				local owns, answered = ownsPass(player, product.id)
				local _, flags = Profiles.get(player)
				if not flags then
					return
				end
				if owns then
					flags[product.flag] = true
				end
				-- Only a failed question is asked again; a paid pass must not vanish because of one error.
				if answered then
					break
				end
				task.wait(attempt * 3)
			end
		end
	end
	Profiles.changed(player)
end

function Shop.buy(player: Player, payload)
	local key = payload.productKey
	local product = Purchases.get(key)
	local data, flags = Profiles.get(player)
	if not product or not data then
		return false, "Unknown item."
	end
	if product.randomItem and flags.randomItemsRestricted then
		return false, "Not available in your region."
	end
	if Purchases.isOwned(data, flags, key) then
		return false, "You already own this."
	end
	if product.id == 0 then
		if not RunService:IsStudio() then
			return false, "Coming soon!"
		end
		-- Studio only: the same grant path as a real receipt, without Robux.
		if product.kind == "pass" then
			flags[product.flag] = true
		else
			Purchases.grantReceipt(data, "studio_" .. game:GetService("HttpService"):GenerateGUID(false), key)
		end
		Profiles.changed(player)
		return true
	end
	if product.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, product.id)
	else
		MarketplaceService:PromptProductPurchase(player, product.id)
	end
	return true
end

function Shop.start()
	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local key = keyByProductId[receipt.ProductId]
		if not player or not key then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- A receipt from an earlier session can arrive before the profile is loaded.
		local deadline = os.clock() + 30
		while player.Parent and not Profiles.get(player) and os.clock() < deadline do
			task.wait(0.5)
		end
		if Profiles.grantReceipt(player, receipt.PurchaseId, key) then
			Analytics.event(player, "Purchase", receipt.CurrencySpent, { key })
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- Exploiters can fake this event, so ownership is always asked from Roblox before anything unlocks.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		for key, product in Products.defs do
			if product.kind == "pass" and product.id == passId and passId > 0 then
				for _ = 1, 5 do
					if ownsPass(player, passId) then
						local _, flags = Profiles.get(player)
						if flags then
							flags[product.flag] = true
							Profiles.changed(player)
							Analytics.event(player, "Purchase", product.robux, { key })
						end
						return
					end
					task.wait(2)
				end
			end
		end
	end)
end

return Shop
