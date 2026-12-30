-- Season pass: a horizontal track with a free and a premium row. Cosmetics and stars only.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Icons = require(script.Parent.Icons)
local config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config")
local BattlePass = require(config.BattlePass)
local Products = require(config.Products)
local Skins = require(config.Skins)

local PassScreen = {}

local COLUMN = 140
local CELL = 166

local root, gui, panel, track, footer, setXp

local function send(action, payload, success)
	local ok, result = Api.request(action, payload)
	if not ok then
		Sound.play("error")
		Toast.show(tostring(result), Kit.colors.red)
	elseif success then
		Sound.play("reward")
		Toast.show(success, Kit.colors.green)
	end
end

local function skinArt(parent, skinId)
	local skin = Skins.defs[skinId]
	local props = {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(46, 46),
		Parent = parent,
	}
	if skin.kind == "hero" then
		local ok = pcall(function()
			require(script.Parent.HeroIcon).create(props, skin.heroId, 1, skinId)
		end)
		if ok then
			return
		end
		props.BackgroundColor3 = skin.palette.primary
		Kit.make("Frame", props, { Kit.corner(26), Kit.stroke(skin.palette.accent, 4) })
	else
		props.Size = UDim2.fromOffset(34, 34)
		props.AnchorPoint = Vector2.new(0.5, 0.5)
		props.Position = UDim2.new(0.5, 0, 0, 32)
		props.Rotation = 45
		props.BackgroundColor3 = skin.color
		Kit.make("Frame", props, { Kit.corner(6), Kit.stroke() })
	end
end

local function cell(column, tier, premium, pass, reached)
	local reward = BattlePass.tiers[tier][if premium then "premium" else "free"]
	local claimed = (if premium then pass.claimedPremium else pass.claimedFree) or {}
	local frame = Kit.make("Frame", {
		BackgroundColor3 = if premium
			then Kit.colors.gold:Lerp(Kit.colors.paper, 0.5)
			else Kit.colors.paperDark,
		Position = UDim2.fromOffset(0, if premium then 34 + CELL + 8 else 34),
		Size = UDim2.fromOffset(COLUMN - 8, CELL),
		Parent = column,
	}, {
		Kit.corner(14),
		Kit.stroke(if tier <= reached then Kit.colors.green else nil, if tier <= reached then 4 else 2),
	})
	if reward.skin then
		skinArt(frame, reward.skin)
		Kit.label({
			Text = Skins.defs[reward.skin].name,
			TextSize = 16,
			Position = UDim2.fromOffset(2, 54),
			Size = UDim2.new(1, -4, 0, 32),
			Parent = frame,
		})
	else
		Icons.row(
			{ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 56), Parent = frame },
			"star",
			42,
			{ Text = tostring(reward.stars), FontFace = Kit.fontBold, TextSize = 34 }
		)
	end

	local at = { Position = UDim2.new(0, 6, 1, -80), Size = UDim2.new(1, -12, 0, 74), Parent = frame }
	local status, icon
	if claimed[tostring(tier)] then
		status, icon = "Claimed", "check"
	elseif premium and not pass.premium then
		status, icon = "Premium", "lock"
	elseif tier > reached then
		status, icon = "Locked", "lock"
	end
	if status then
		Icons.row(at, icon, 28, { Text = status, TextSize = 20 })
		return
	end
	at.Text = "Claim"
	at.TextSize = 22
	at.Color = Kit.colors.green
	Kit.button(at, function()
		send("claimPass", { tier = tier, premium = premium }, "Reward claimed!")
	end)
end

local function renderFooter(pass, stars)
	Kit.clear(footer)
	Kit.label({
		Text = "Cosmetics and stars only, no extra power.",
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, -440, 0, 40),
		Parent = footer,
	})
	if pass.premium then
		Icons.row({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 20),
			Size = UDim2.fromOffset(300, 40),
			Parent = footer,
		}, "check", 32, { Text = "Premium unlocked", FontFace = Kit.fontBold, TextSize = 24 })
		return
	end
	local def = Products.defs.PremiumPass
	local forSale = def.id ~= 0 or RunService:IsStudio()
	local restricted = Store.get("profile").flags.randomItemsRestricted
	local buy = Kit.button({
		Text = if forSale then `Unlock premium\n{def.robux} Robux` else "Coming soon",
		Color = Kit.colors.green,
		TextSize = 20,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -220, 0, 0),
		Size = UDim2.fromOffset(210, 86),
		Parent = footer,
	}, function()
		send("buy", { productKey = "PremiumPass" })
	end)
	buy.Visible = not restricted -- the star price below stays available
	if not forSale then
		Kit.setButton(buy, nil, Kit.colors.gray, false)
	end

	local text = `Unlock premium\n{def.starPrice} (you: {stars})`
	local armed = false
	local button, icon
	button = Kit.button({
		Text = text,
		Color = Kit.colors.orange,
		TextSize = 20,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(210, 86),
		Parent = footer,
	}, function()
		if not armed then
			armed = true
			button.Text = "Tap to confirm"
			icon.Visible = false
			task.delay(3, function()
				armed = false
				button.Text = text
				icon.Visible = true
			end)
			return
		end
		armed = false
		button.Text = text
		icon.Visible = true
		send("buyWithStars", { itemKey = "PremiumPass" }, "Premium unlocked!")
	end)
	icon = Icons.onButton(button, "star", 30)
end

local function reachedTier(pass)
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
		setXp(
			into / BattlePass.XP_PER_TIER,
			`Tier {reached}  -  {into} / {BattlePass.XP_PER_TIER} XP to tier {reached + 1}`
		)
	end
	Kit.clear(track)
	for tier = 1, #BattlePass.tiers do
		local column = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset((tier - 1) * COLUMN + 4, 0),
			Size = UDim2.new(0, COLUMN, 1, 0),
			Parent = track,
		})
		Kit.label({
			Text = `Tier {tier}`,
			FontFace = Kit.fontBold,
			TextSize = 22,
			Size = UDim2.new(1, -8, 0, 28),
			Parent = column,
		})
		cell(column, tier, false, pass, reached)
		cell(column, tier, true, pass, reached)
	end
	renderFooter(pass, profile.stars)
end

local function update()
	local open = Store.get("screen") == "Pass" and Store.get("run") == nil
	if open == gui.Enabled then
		return
	end
	gui.Enabled = open
	if open then
		render()
		Kit.popIn(panel)
		local profile = Store.get("profile")
		if profile then
			-- Waits a frame so the canvas has its size before scrolling to the current tier.
			task.defer(function()
				track.CanvasPosition =
					Vector2.new(math.max(0, reachedTier(profile.pass) - 2) * COLUMN * root.UIScale.Scale, 0)
			end)
		end
	end
end

function PassScreen.start()
	root, gui = Kit.screen("Pass", 10)
	gui.Enabled = false
	Kit.backdrop({ Parent = root })
	local content
	content, panel = Kit.panel(root, BattlePass.SEASON_NAME, Vector2.new(1040, 600), function()
		Store.set("screen", nil)
	end, Kit.colors.gold)
	local _, set = Kit.bar({ Size = UDim2.new(1, 0, 0, 34), Parent = content }, Kit.colors.purple)
	setXp = set
	for i, text in { "FREE", "PREMIUM" } do
		Kit.label({
			Text = text,
			FontFace = Kit.fontBold,
			TextSize = 22,
			Position = UDim2.fromOffset(0, 44 + 34 + (i - 1) * (CELL + 8)),
			Size = UDim2.fromOffset(100, CELL),
			Parent = content,
		})
	end
	track = Kit.scroll({
		Position = UDim2.fromOffset(104, 44),
		Size = UDim2.new(1, -104, 0, 34 + CELL * 2 + 8 + 16),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		CanvasSize = UDim2.fromOffset(#BattlePass.tiers * COLUMN + 8, 0),
		ScrollingDirection = Enum.ScrollingDirection.X,
		Parent = content,
	})
	footer = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 86),
		Parent = content,
	})

	Store.observe("screen", update)
	Store.observe("run", update)
	Store.observe("profile", function()
		if gui.Enabled then
			render()
		end
	end)
end

return PassScreen
