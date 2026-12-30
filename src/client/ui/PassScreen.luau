-- Season pass: a horizontal track with a free and a premium row. Cosmetics and stars only.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BattlePass = require(Shared.config.BattlePass)
local Products = require(Shared.config.Products)
local Skins = require(Shared.config.Skins)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local PassScreen = {}

local COLUMN = 160
local CELL = 158
local HEAD = 36
local SIDE = 116

local view, track, footer, setXp
local pool = ModelView.pool()

local function skinArt(cell: Frame, skinId: string)
	local skin = Skins.defs[skinId]
	local color = if skin.kind == "crystal" then skin.color else skin.palette.accent
	Scene.image("glow", {
		Position = UDim2.new(0.5, 0, 0, 42),
		Size = UDim2.fromOffset(240, 180),
		ImageColor3 = color,
		ImageTransparency = 0.35,
		Parent = cell,
	})
	if skin.kind == "hero" then
		pool.hero({
			Name = "Pass",
			Position = UDim2.fromOffset(4, 2),
			Size = UDim2.new(1, -8, 0, 72),
			Parent = cell,
		}, skin.heroId, 1, skinId, { aspect = 1.9 })
	else
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 38),
			Size = UDim2.fromOffset(38, 38),
			Rotation = 45,
			BackgroundColor3 = skin.color,
			Parent = cell,
		}, { Kit.corner(4), Kit.stroke(Kit.colors.white, 2) })
	end
	ScreenUtil.line({
		Text = skin.name,
		TextSize = 20,
		Position = UDim2.fromOffset(4, 68),
		Size = UDim2.new(1, -8, 0, 26),
		ZIndex = 3,
		Parent = cell,
	})
end

local function rewardCell(column: Frame, tier: number, premium: boolean, pass, reached: number)
	local reward = BattlePass.tiers[tier][if premium then "premium" else "free"]
	local claimed = ((if premium then pass.claimedPremium else pass.claimedFree) or {})[tostring(tier)]
	local open = tier <= reached and not claimed and (not premium or pass.premium)
	local card = ScreenUtil.card({
		Position = UDim2.fromOffset(0, HEAD + (if premium then CELL + 8 else 0)),
		Size = UDim2.fromOffset(COLUMN - 10, CELL),
		ClipsDescendants = true,
		Parent = column,
	}, if claimed then nil elseif premium then Kit.colors.gold else Kit.colors.crystal, open)
	if reward.skin then
		skinArt(card, reward.skin)
	else
		Icons.row(
			{ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 56), Parent = card },
			"star",
			44,
			{ Text = tostring(reward.stars), FontFace = Kit.fontBold, TextSize = 40 }
		)
	end

	if open then
		Kit.button({
			Name = "Claim",
			Text = "CLAIM",
			Color = Kit.colors.orange,
			TextSize = 25,
			Position = UDim2.new(0, 6, 1, -64),
			Size = UDim2.new(1, -12, 0, 58),
			ZIndex = 4,
			Parent = card,
		}, function()
			ScreenUtil.request("claimPass", { tier = tier, premium = premium }, "Reward claimed!")
		end)
		return
	end
	local icon = if claimed then "check" else "lock"
	local text = if claimed then "Claimed" elseif premium and not pass.premium then "Premium" else "Locked"
	Icons.row(
		{ Position = UDim2.new(0, 6, 1, -54), Size = UDim2.new(1, -12, 0, 44), Parent = card },
		icon,
		24,
		{ Text = text, TextSize = 21, TextColor3 = Kit.colors.muted }
	)
end

local function renderFooter(profile)
	Kit.clear(footer)
	local pass = profile.pass
	ScreenUtil.line({
		Text = "Cosmetics and stars only, no extra power.",
		FontFace = Kit.font,
		TextSize = 22,
		TextColor3 = Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -560, 1, 0),
		Parent = footer,
	})
	if pass.premium then
		Icons.row({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0, 300, 1, 0),
			Parent = footer,
		}, "check", 34, { Text = "Premium unlocked", FontFace = Kit.fontBold, TextSize = 27 })
		return
	end
	local def = Products.defs.PremiumPass
	local forSale = def.id ~= 0 or RunService:IsStudio()
	local buy = Kit.button({
		Name = "BuyPremium",
		Text = if forSale then `PREMIUM\n{def.robux} Robux` else "Coming soon",
		Color = Kit.colors.green,
		TextSize = 24,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -274, 0, 0),
		Size = UDim2.fromOffset(262, 86),
		Parent = footer,
	}, function()
		ScreenUtil.request("buy", { productKey = "PremiumPass" })
	end)
	buy.Visible = not profile.flags.randomItemsRestricted -- the star price below stays available
	if not forSale then
		Kit.setButton(buy, nil, Kit.colors.gray, false)
	end

	local text = `PREMIUM\n{def.starPrice} (you: {profile.stars})`
	local armed = false
	local button, icon
	local function disarm()
		armed = false
		button.Text = text
		icon.Visible = true
	end
	-- Two taps, so a stray touch never spends saved stars.
	button = Kit.button({
		Name = "StarPremium",
		Text = text,
		Color = Kit.colors.orange,
		TextSize = 24,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(262, 86),
		Parent = footer,
	}, function()
		if not armed then
			armed = true
			button.Text = "Press to confirm"
			icon.Visible = false
			task.delay(3, disarm)
			return
		end
		disarm()
		ScreenUtil.request("buyWithStars", { itemKey = "PremiumPass" }, "Premium unlocked!")
	end)
	icon = Icons.onButton(button, "star", 34)
end

local function reachedTier(pass): number
	return math.min(#BattlePass.tiers, (pass.xp or 0) // BattlePass.XP_PER_TIER)
end

local function render()
	local profile = Store.get("profile")
	if not profile then
		return
	end
	local pass = profile.pass
	local reached = reachedTier(pass)
	if reached >= #BattlePass.tiers then
		setXp(1, "All tiers reached!")
	else
		local into = (pass.xp or 0) - reached * BattlePass.XP_PER_TIER
		setXp(into / BattlePass.XP_PER_TIER, `{BattlePass.XP_PER_TIER - into} XP to tier {reached + 1}`)
	end
	pool.park()
	Kit.clear(track)
	for tier = 1, #BattlePass.tiers do
		local column = ScreenUtil.box({
			Position = UDim2.fromOffset((tier - 1) * COLUMN + 4, 0),
			Size = UDim2.new(0, COLUMN, 1, 0),
			Parent = track,
		})
		ScreenUtil.line({
			Text = `Tier {tier}`,
			TextSize = 24,
			TextColor3 = if tier <= reached then Kit.colors.gold else Kit.colors.muted,
			Size = UDim2.new(1, -10, 0, HEAD - 4),
			Parent = column,
		})
		rewardCell(column, tier, false, pass, reached)
		rewardCell(column, tier, true, pass, reached)
	end
	renderFooter(profile)
end

function PassScreen.start()
	-- "Season 1: First Wave" is too long for a title on a phone, so the number moves to the track.
	local season, name = string.match(BattlePass.SEASON_NAME, "^(.-):%s*(.+)$")
	view = ScreenUtil.stage("Pass", name or BattlePass.SEASON_NAME, Kit.colors.gold)
	local content = view.content
	ScreenUtil.line({
		Text = season or "Season",
		TextSize = 25,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(SIDE, 34),
		Parent = content,
	})
	local _, set = Kit.bar(
		{ Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 0, 34), Parent = content },
		Kit.colors.purple
	)
	setXp = set
	for i, text in { "Free", "Premium" } do
		ScreenUtil.line({
			Text = text,
			TextSize = 27,
			TextColor3 = if i == 1 then Kit.colors.crystal else Kit.colors.gold,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(0, 42 + HEAD + (i - 1) * (CELL + 8)),
			Size = UDim2.fromOffset(SIDE - 8, CELL),
			Parent = content,
		})
	end
	track = Kit.scroll({
		Position = UDim2.fromOffset(SIDE, 42),
		Size = UDim2.new(1, -SIDE, 0, HEAD + CELL * 2 + 8 + 14),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		CanvasSize = UDim2.fromOffset(#BattlePass.tiers * COLUMN + 8, 0),
		ScrollingDirection = Enum.ScrollingDirection.X,
		Parent = content,
	})
	footer = ScreenUtil.box({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 86),
		Parent = content,
	})

	view.start(render, function()
		local profile = Store.get("profile")
		if profile then
			-- Waits a frame so the canvas has its size before scrolling to the current tier.
			task.defer(function()
				local tier = math.max(0, reachedTier(profile.pass) - 2)
				track.CanvasPosition = Vector2.new(tier * COLUMN * view.root.UIScale.Scale, 0)
			end)
		end
	end)
end

return PassScreen
