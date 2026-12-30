-- The numbers from ANALYTICS.md, sent from the server. Failing to log must never hurt the game.
-- Events only arrive from a published place.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

local ONBOARDING = {
	"Joined",
	"StartedRun",
	"PlacedHero",
	"ClearedWave1",
	"UpgradedHero",
	"BecameHero",
	"EvolvedHero",
	"FinishedRun",
	"Summoned",
}

local function safely(fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("analytics", err)
	end
end

function Analytics.onboarding(player: Player, step: string)
	local index = table.find(ONBOARDING, step)
	if index then
		safely(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, index, step)
		end)
	end
end

-- fields: up to three short strings, shown as breakdowns in the dashboard
function Analytics.event(player: Player, name: string, value: number?, fields: { string }?)
	local custom = {}
	for i, field in fields or {} do
		custom[(Enum.AnalyticsCustomFieldKeys :: any)["CustomField0" .. i].Name] = field
	end
	safely(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1, custom)
	end)
end

function Analytics.stars(player: Player, amount: number, balance: number, reason: string)
	if amount == 0 then
		return
	end
	safely(function()
		AnalyticsService:LogEconomyEvent(
			player,
			if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Stars",
			math.abs(amount),
			math.max(balance, 0),
			reason
		)
	end)
end

return Analytics
