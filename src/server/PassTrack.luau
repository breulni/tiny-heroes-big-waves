-- Battle pass experience and claims. Cosmetics and stars only.
local Shared = game:GetService("ReplicatedStorage").Shared
local BattlePass = require(Shared.config.BattlePass)

local PassTrack = {}

function PassTrack.tier(xp)
	return math.min(math.floor(xp / BattlePass.XP_PER_TIER), #BattlePass.tiers)
end

function PassTrack.addXp(data, amount)
	data.pass.xp = math.min(data.pass.xp + amount, BattlePass.XP_PER_TIER * #BattlePass.tiers)
end

function PassTrack.claim(data, tier, premium)
	if type(tier) ~= "number" or not BattlePass.tiers[tier] then
		return false, "Unknown tier."
	end
	premium = premium == true
	if premium and not data.pass.premium then
		return false, "Unlock the Premium Pass first."
	end
	if PassTrack.tier(data.pass.xp) < tier then
		return false, "Keep playing to reach this tier."
	end
	local claimed = if premium then data.pass.claimedPremium else data.pass.claimedFree
	local key = tostring(tier)
	if claimed[key] then
		return false, "Already claimed."
	end
	claimed[key] = true
	local reward = if premium then BattlePass.tiers[tier].premium else BattlePass.tiers[tier].free
	if reward.stars then
		data.stars += reward.stars
	end
	if reward.skin then
		data.skins[reward.skin] = true
	end
	return true, reward
end

return PassTrack
