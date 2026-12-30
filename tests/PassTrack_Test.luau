local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local PassTrack = require(Server.PassTrack)
local PlayerData = require(Server.PlayerData)
local BattlePass = require(Shared.config.BattlePass)

local MAX_XP = BattlePass.XP_PER_TIER * #BattlePass.tiers

local function player(xp, premium)
	local data = PlayerData.template()
	data.stars = 0
	data.pass.xp = xp or 0
	data.pass.premium = premium == true
	return data
end

return function(t)
	local expect = t.expect

	t.test("tiers come every 300 xp and stop at 20", function()
		expect.equal(PassTrack.tier(0), 0)
		expect.equal(PassTrack.tier(299), 0)
		expect.equal(PassTrack.tier(300), 1)
		expect.equal(PassTrack.tier(MAX_XP), 20)
		expect.equal(PassTrack.tier(MAX_XP * 10), 20)
		local data = player()
		PassTrack.addXp(data, 100)
		PassTrack.addXp(data, 250)
		expect.equal(data.pass.xp, 350)
		PassTrack.addXp(data, 1e9)
		expect.equal(data.pass.xp, MAX_XP)
	end)
	t.test("a reached tier pays the free reward once", function()
		local data = player(300)
		local ok, reward = PassTrack.claim(data, 1, false)
		expect.truthy(ok)
		expect.equal(data.stars, reward.stars)
		expect.falsy(PassTrack.claim(data, 1, false))
		expect.equal(data.stars, reward.stars)
	end)
	t.test("an unreached tier pays nothing", function()
		local data = player(599, true)
		for _, premium in { false, true } do
			expect.falsy(PassTrack.claim(data, 2, premium))
			expect.falsy(PassTrack.claim(data, 20, premium))
		end
		expect.equal(data.stars, 0)
		expect.equal(next(data.pass.claimedFree), nil)
		expect.equal(next(data.pass.claimedPremium), nil)
	end)
	t.test("premium rewards need the pass, also with a truthy non boolean", function()
		local data = player(MAX_XP)
		expect.falsy(PassTrack.claim(data, 1, true))
		expect.equal(next(data.skins), nil)
		for _, bad in { "true", 1, {} } do
			PassTrack.claim(data, 1, bad)
		end
		expect.equal(next(data.skins), nil)
		expect.equal(next(data.pass.claimedPremium), nil)
	end)
	t.test("free and premium are claimed separately, each once", function()
		local data = player(MAX_XP, true)
		for tier = 1, 20 do
			for _, premium in { false, true } do
				expect.truthy(PassTrack.claim(data, tier, premium))
				expect.falsy(PassTrack.claim(data, tier, premium))
			end
		end
		local stars, skins = 0, 0
		for _, tier in BattlePass.tiers do
			for _, reward in { tier.free, tier.premium } do
				stars += reward.stars or 0
				if reward.skin then
					skins += 1
					expect.equal(data.skins[reward.skin], true)
				end
			end
		end
		expect.equal(data.stars, stars)
		expect.equal(skins, 3)
	end)
	t.test("nonsense tiers are refused without errors", function()
		local data = player(MAX_XP, true)
		local bad = { "1", "", 1.5, 0, -1, 21, 1e300, math.huge, -math.huge, 0 / 0, {}, true, false }
		for _, tier in bad do
			for _, premium in { false, true } do
				expect.falsy(PassTrack.claim(data, tier, premium))
			end
		end
		expect.falsy(PassTrack.claim(data, nil, false))
		expect.equal(data.stars, 0)
		expect.equal(next(data.pass.claimedFree), nil)
		expect.equal(next(data.pass.claimedPremium), nil)
		expect.equal(next(data.skins), nil)
	end)
end
