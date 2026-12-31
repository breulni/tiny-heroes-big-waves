-- Panel on the left for the selected tower: fight as it, upgrade it, fire its special, choose its targets, sell it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local HeroStats = require(Shared.HeroStats)
local Store = require(script.Parent.Parent.Store)
local Possess = require(script.Parent.Parent.world.Possess)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local HeroIcon = require(script.Parent.HeroIcon)
local Icons = require(script.Parent.Icons)
local Toast = require(script.Parent.Toast)

local TowerPanel = {}

local WIDTH = 292
-- Top edge of the buttons, and room for the ones that are there: { name, height }
local ACTIONS_Y = 202
local ACTIONS = { { "become", 74 }, { "upgrade", 74 }, { "special", 74 }, { "target", 72 } }
local TARGETS = { "first", "strong", "fast", "near" }
local TARGET_NAMES = { first = "First", strong = "Strongest", fast = "Fastest", near = "Nearest" }
local TARGET_ICONS = { first = "flag", strong = "skull", fast = "speed", near = "target" }
local BETTER = Color3.fromRGB(140, 226, 112)
local DISABLED = Color3.fromRGB(58, 60, 74)

local localId
local panel
local ui = {}
local iconKey, targetShown

local function selectedTower()
	local run = Store.get("run")
	local selection = Store.get("selection")
	if not run or not selection or selection.kind ~= "tower" then
		return nil
	end
	return run.towers[selection.towerId], run, selection
end

local function request(action, payload)
	local tower = selectedTower()
	if tower then
		payload = payload or {}
		payload.towerId = tower.id
		HudKit.request(action, payload)
	end
end

-- A hero whose owner left belongs to the whole team, same rule as on the server.
function TowerPanel.canControl(tower, run): boolean
	if tower.owner == localId then
		return true
	end
	for _, player in run.players do
		if player.userId == tower.owner then
			return false
		end
	end
	return true
end

local function setStat(row, now: number, after: number?, format: string)
	row.now.Text = string.format(format, now)
	local text = after and string.format(format, after) or ""
	row.after.Text = if text ~= row.now.Text then text else ""
	row.arrow.Visible = row.after.Text ~= ""
end

local function updateSpecial()
	local tower, run = selectedTower()
	if not tower or not panel.Visible then
		return
	end
	local stunned = HudKit.left(tower.stunnedUntil)
	ui.stunned.Visible = stunned > 0
	if stunned > 0 then
		ui.stunnedText.Text = string.format("Stunned %.0f", stunned)
	end
	local left = math.max(HudKit.left(tower.readyAt), stunned)
	local total = HeroStats.specialCooldown(tower.heroId, tower.trait) / (run.speed or 1)
	ui.fill.Size = UDim2.fromScale(math.clamp(1 - left / total, 0, 1), 1)
	ui.fill.BackgroundColor3 = if left <= 0 then Kit.colors.orange else Kit.colors.blue
	ui.specialWait.Text = if left > 0 then tostring(math.ceil(left)) else ""
	ui.specialIcon.Visible = left <= 0
end

local function refreshUpgrade(tower, run)
	local cost = HeroStats.upgradeCost(tower.heroId, tower.trait, tower.level + 1)
	local evolve = tower.level == Heroes.MAX_LEVEL
	local text, color, enabled = "UPGRADE", Kit.colors.green, true
	if tower.level >= Heroes.CHAMPION then
		text, color, enabled, cost = "CHAMPION", Kit.colors.purple, false, nil
	elseif evolve and not tower.champion then
		text, color, enabled, cost = "Unlock Champion in Team", DISABLED, false, nil
	elseif evolve then
		text, color = "EVOLVE", Kit.colors.purple
	end
	local short = cost ~= nil and run.coins < cost
	Kit.setButton(ui.upgrade, nil, if short then DISABLED else color, enabled)
	ui.upgradeText.Text = text
	ui.upgradeText.TextSize = if cost then 26 else 21
	ui.upgradeText.Size = UDim2.new(1, if cost then -112 else -20, 1, 0)
	ui.upgradePrice.Visible = cost ~= nil
	ui.upgradeCost.Text = tostring(cost or "")
	ui.upgradeCost.TextColor3 = if short then Color3.fromRGB(255, 96, 84) else Color3.fromRGB(255, 226, 150)
end

-- A hero of a teammate only shows its numbers; one whose owner left cannot be become, but the rest works.
local function layoutActions(own: boolean, mine: boolean)
	local y = ACTIONS_Y
	for _, entry in ACTIONS do
		local button = ui[entry[1]]
		button.Visible = mine and (own or entry[1] ~= "become")
		if button.Visible then
			button.Position = UDim2.fromOffset(10, y)
			y += entry[2] + 6
		end
	end
	ui.sell.Visible = mine
	ui.sell.Position = UDim2.fromOffset(182, ui.target.Position.Y.Offset)
	panel.Size = UDim2.fromOffset(WIDTH, y + 4)
end

local function refresh()
	local tower, run, selection = selectedTower()
	if not tower or Store.get("result") then
		panel.Visible = false
		-- The tower was sold or the run ended: drop the stale selection.
		if selection then
			Store.set("selection", nil)
		end
		return
	end
	local def = Heroes.defs[tower.heroId]
	local level = tower.level
	local mine = TowerPanel.canControl(tower, run)

	local key = `{tower.heroId}/{level}/{tower.skin}`
	if key ~= iconKey then
		iconKey = key
		if ui.icon then
			ui.icon:Destroy()
		end
		ui.icon = HeroIcon.create({
			Size = UDim2.fromOffset(96, 96),
			Position = UDim2.fromOffset(10, 10),
			Parent = panel,
		}, tower.heroId, level, tower.skin)
	end
	ui.name.Text = def.formNames[level]
	ui.owner.Text = if tower.owner == localId then "" else tower.ownerName
	for i, pip in ui.pips do
		pip.BackgroundColor3 = if i > level
			then Kit.colors.ink
			elseif i == Heroes.CHAMPION then Color3.fromRGB(150, 90, 255)
			else Kit.colors.gold
	end

	local now = HeroStats.form(tower.heroId, level, tower.trait)
	local after = if level < Heroes.CHAMPION
		then HeroStats.form(tower.heroId, level + 1, tower.trait)
		else nil
	setStat(ui.damage, now.damage, after and after.damage, "%.0f")
	setStat(ui.speed, 1 / now.interval, after and 1 / after.interval, "%.1f/s")
	setStat(ui.range, now.range, after and after.range, "%.0f")

	refreshUpgrade(tower, run)
	layoutActions(tower.owner == localId, mine)
	Kit.setButton(ui.become, nil, nil, tower.driver == nil)
	ui.specialName.Text = def.special.name

	local targeting = tower.targeting or "first"
	if targeting ~= targetShown then
		targetShown = targeting
		if ui.targetIcon then
			ui.targetIcon:Destroy()
		end
		ui.targetIcon = Icons.create(TARGET_ICONS[targeting], 34, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, -1),
			Parent = ui.target,
		})
		ui.targetName.Text = TARGET_NAMES[targeting]
	end
	ui.sellValue.Text = `+{math.floor(tower.spent * Balance.SELL_REFUND)}`

	if not panel.Visible then
		panel.Visible = true
		Kit.popIn(panel)
	end
	updateSpecial()
end

local function text(props)
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextWrapped = props.TextWrapped or false
	props.ZIndex = props.ZIndex or 2
	return Kit.label(props)
end

local function buildHeader()
	ui.name = text({
		Text = "",
		FontFace = Kit.fontTitle,
		TextSize = 28,
		TextWrapped = true,
		LineHeight = 0.85,
		TextColor3 = Kit.colors.gold,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(114, 10),
		Size = UDim2.fromOffset(112, 56),
		Parent = panel,
	})
	ui.owner = text({
		Text = "",
		TextSize = 20,
		TextColor3 = Kit.colors.muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(114, 64),
		Size = UDim2.fromOffset(94, 20),
		Parent = panel,
	})
	ui.pips = {}
	for i = 1, Heroes.CHAMPION do
		ui.pips[i] = Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(124 + (i - 1) * 25, 95),
			Size = UDim2.fromOffset(15, 15),
			Rotation = 45,
			ZIndex = 2,
			Parent = panel,
		}, { Kit.stroke(Kit.colors.edge, 2) })
	end
	local close = Kit.button({
		Name = "Close",
		Text = "",
		Color = Kit.colors.red,
		Size = UDim2.fromOffset(74, 74),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 8, 0, -8),
		ZIndex = 3,
		Parent = panel,
	}, function()
		Store.set("selection", nil)
	end)
	Icons.create("close", 32, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Parent = close,
	})
	-- Over the portrait while a boss has stunned the hero.
	ui.stunned = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.25,
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(96, 96),
		ZIndex = 5,
		Visible = false,
		Parent = panel,
	}, { Kit.corner(5) })
	Icons.create("chains", 66, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		ZIndex = 5,
		Parent = ui.stunned,
	})
	ui.stunnedText = Kit.title({
		Text = "",
		TextSize = 21,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 6,
		Parent = ui.stunned,
	})
end

local function buildStat(index, name)
	local y = 116 + (index - 1) * 27
	text({
		Text = name,
		TextSize = 23,
		TextColor3 = Kit.colors.muted,
		Position = UDim2.fromOffset(16, y),
		Size = UDim2.fromOffset(90, 26),
		Parent = panel,
	})
	return {
		now = text({
			Text = "",
			FontFace = Kit.fontBold,
			TextSize = 25,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromOffset(100, y),
			Size = UDim2.fromOffset(72, 26),
			Parent = panel,
		}),
		arrow = Icons.create("play", 13, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(190, y + 14),
			Parent = panel,
		}, BETTER),
		after = text({
			Text = "",
			FontFace = Kit.fontBold,
			TextSize = 25,
			TextColor3 = BETTER,
			Position = UDim2.fromOffset(206, y),
			Size = UDim2.fromOffset(76, 26),
			Parent = panel,
		}),
	}
end

local function action(name, height, color, onClick)
	return Kit.button({
		Name = name,
		Text = "",
		Color = color,
		Size = UDim2.new(1, -20, 0, height),
		ZIndex = 2,
		Parent = panel,
	}, onClick)
end

local function buildActions()
	ui.become = action("Become", 74, Color3.fromRGB(214, 142, 40), function()
		local tower = selectedTower()
		if tower then
			local ok, message = Possess.start(tower.id)
			if not ok then
				Toast.show(tostring(message), Kit.colors.red)
			end
		end
	end)
	Icons.create("become", 58, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, -1),
		Parent = ui.become,
	}, Color3.fromRGB(255, 226, 150))
	Kit.title({
		Text = "FIGHT",
		TextSize = 34,
		Position = UDim2.fromOffset(74, 0),
		Size = UDim2.new(1, -84, 1, -2),
		Parent = ui.become,
	})
	-- A slow glint, so the eye finds the button that makes this game different.
	ui.glint = Kit.glow(ui.become, Kit.colors.gold, UDim2.fromScale(1.25, 2), -1)
	Kit.pulse(ui.glint, 1.08)

	ui.upgrade = action("Upgrade", 74, Kit.colors.green, function()
		request("upgrade")
	end)
	ui.upgradeText = Kit.title({
		Text = "",
		TextSize = 26,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -112, 1, -2),
		Parent = ui.upgrade,
	})
	ui.upgradePrice, ui.upgradeCost = Icons.row({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 0),
		Size = UDim2.new(0, 96, 1, -2),
		Parent = ui.upgrade,
	}, "coin", 30, { Text = "", FontFace = Kit.fontBold, TextSize = 28 })

	ui.special = action("Special", 74, Kit.colors.ink, function()
		request("special")
	end)
	ui.fill = Kit.make("Frame", { Size = UDim2.fromScale(0, 1), ZIndex = 0, Parent = ui.special }, {
		Kit.corner(6),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(110, 110, 110)),
		}),
	})
	ui.specialIcon = Icons.create("flame", 42, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 36, 0.5, -2),
		ZIndex = 2,
		Parent = ui.special,
	})
	ui.specialWait = Kit.title({
		Text = "",
		TextSize = 34,
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(0, 60, 1, -2),
		ZIndex = 2,
		Parent = ui.special,
	})
	ui.specialName = Kit.title({
		Text = "",
		TextSize = 25,
		Position = UDim2.fromOffset(64, 0),
		Size = UDim2.new(1, -74, 1, -2),
		ZIndex = 2,
		Parent = ui.special,
	})

	ui.target = action("Target", 72, Kit.colors.paperDark, function()
		local tower = selectedTower()
		if tower then
			local index = table.find(TARGETS, tower.targeting or "first") or 1
			request("target", { mode = TARGETS[index % #TARGETS + 1] })
		end
	end)
	ui.target.Size = UDim2.fromOffset(166, 72)
	text({
		Text = "Target",
		TextSize = 20,
		TextColor3 = Kit.colors.muted,
		Position = UDim2.fromOffset(52, 10),
		Size = UDim2.new(1, -56, 0, 20),
		Parent = ui.target,
	})
	ui.targetName = text({
		Text = "",
		FontFace = Kit.fontBold,
		TextSize = 25,
		Position = UDim2.fromOffset(52, 30),
		Size = UDim2.new(1, -56, 0, 28),
		Parent = ui.target,
	})
	ui.sell = action("Sell", 72, Color3.fromRGB(110, 40, 44), function()
		request("sell")
	end)
	ui.sell.Size = UDim2.fromOffset(100, 72)
	Kit.label({
		Text = "Sell",
		TextSize = 20,
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.new(1, 0, 0, 20),
		Parent = ui.sell,
	})
	local _, sellValue = Icons.row({
		Position = UDim2.fromOffset(0, 31),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = ui.sell,
	}, "coin", 20, { Text = "", FontFace = Kit.fontBold, TextSize = 21 })
	ui.sellValue = sellValue
end

function TowerPanel.start()
	localId = Players.LocalPlayer.UserId
	local root = Kit.screen("TowerPanel", 2)
	panel = Kit.plate({
		Name = "Panel",
		BackgroundColor3 = Kit.colors.paperDark,
		BackgroundTransparency = 0,
		Position = UDim2.fromOffset(12, 76),
		Size = UDim2.fromOffset(WIDTH, ACTIONS_Y),
		Active = true,
		Visible = false,
		Parent = root,
	})
	buildHeader()
	ui.damage, ui.speed, ui.range = buildStat(1, "Damage"), buildStat(2, "Speed"), buildStat(3, "Range")
	buildActions()
	HudKit.anchors.upgrade, HudKit.anchors.become = ui.upgrade, ui.become
	HudKit.anchors.panel = panel
	Store.observe("run", refresh)
	Store.observe("selection", refresh)
	Store.observe("result", refresh)
	task.spawn(function()
		while true do
			task.wait(0.1)
			updateSpecial()
		end
	end)
end

return TowerPanel
