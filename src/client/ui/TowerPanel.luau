-- Panel on the left for the selected tower: stats, upgrade or evolve, sell and special attack.
-- Also owns the price formulas the other run screens show; the server charges with the same ones.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Traits = require(Shared.config.Traits)
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local HeroIcon = require(script.Parent.HeroIcon)

local TowerPanel = {}

local function traitValue(traitId, field)
	local trait = traitId and Traits.defs[traitId]
	return trait and trait[field] or 1
end

function TowerPanel.placeCost(heroId, traitId): number
	return math.floor(Heroes.defs[heroId].cost * traitValue(traitId, "cost") + 0.5)
end

-- Price of going from `level` to the next one, nil when there is no next one.
function TowerPanel.upgradeCost(heroId, traitId, level): number?
	local factor = if level >= Heroes.MAX_LEVEL then Balance.EVOLVE_COST else Balance.UPGRADE_COST[level + 1]
	if level >= Heroes.CHAMPION then
		return nil
	end
	return math.floor(TowerPanel.placeCost(heroId, traitId) * factor + 0.5)
end

function TowerPanel.cooldownOf(tower): number
	return Heroes.defs[tower.heroId].special.cooldown * traitValue(tower.trait, "cooldown")
end

local localId
local root
local panel
local parts = {}
local iconKey

local function selectedTower()
	local run = Store.get("run")
	local selection = Store.get("selection")
	if not run or not selection or selection.kind ~= "tower" then
		return nil
	end
	return run.towers[selection.towerId], run, selection
end

local function request(action)
	local tower = selectedTower()
	if not tower then
		return
	end
	local ok, message = Api.request(action, { towerId = tower.id })
	if not ok then
		Toast.show(tostring(message), Kit.colors.red)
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

local function statLine(name, now, after, format)
	local text = `{name}  {string.format(format, now)}`
	if after and string.format(format, after) ~= string.format(format, now) then
		text ..= `  <font color="#22903a">▲ {string.format(format, after)}</font>`
	end
	return text
end

local function updateSpecial()
	local tower, run = selectedTower()
	if not tower or not panel.Visible then
		return
	end
	local left = math.max(0, (tower.readyAt or 0) - os.clock())
	local name = Heroes.defs[tower.heroId].special.name
	local total = TowerPanel.cooldownOf(tower) / run.speed
	parts.fill.Size = UDim2.fromScale(math.clamp(1 - left / total, 0, 1), 1)
	parts.fill.BackgroundColor3 = if left <= 0 then Kit.colors.orange else Kit.colors.blue
	parts.specialLabel.Text = if left > 0 then `{name}  {math.ceil(left)}s` else name
end

local function refresh()
	local tower, run, selection = selectedTower()
	if not tower then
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
		if parts.icon then
			parts.icon:Destroy()
		end
		parts.icon = HeroIcon.create(
			{ Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(8, 8), Parent = panel },
			tower.heroId,
			level,
			tower.skin
		)
	end
	parts.name.Text = def.formNames[level]
	parts.owner.Text = if tower.owner == localId then "Yours" else tower.ownerName
	for i, pip in parts.pips do
		pip.BackgroundColor3 = if i > level
			then Kit.colors.paperDark
			elseif i == Heroes.CHAMPION then Kit.colors.purple
			else Kit.colors.gold
	end

	local now, after = def.forms[level], def.forms[level + 1]
	local damage, interval, range =
		traitValue(tower.trait, "damage"),
		traitValue(tower.trait, "interval"),
		traitValue(tower.trait, "range")
	parts.damage.Text = statLine("Damage", now.damage * damage, after and after.damage * damage, "%.0f")
	parts.speed.Text =
		statLine("Speed", 1 / (now.interval * interval), after and 1 / (after.interval * interval), "%.1f/s")
	parts.range.Text = statLine("Range", now.range * range, after and after.range * range, "%.0f")

	local cost = TowerPanel.upgradeCost(tower.heroId, tower.trait, level)
	local text, color, enabled = "Champion!", Kit.colors.purple, false
	if cost then
		local evolve = level == Heroes.MAX_LEVEL
		if evolve and not tower.champion then
			text, color = "Unlock Champion in Team", Kit.colors.gray
		else
			text = if evolve then `EVOLVE  {cost}` else `Upgrade  {cost}`
			color = if run.coins < cost
				then Kit.colors.gray
				elseif evolve then Kit.colors.purple
				else Kit.colors.green
			enabled = mine
		end
	end
	Kit.setButton(parts.upgrade, text, color, enabled)
	parts.upgrade.TextSize = if text == "Unlock Champion in Team" then 18 else 24
	Kit.setButton(parts.sell, `Sell  +{math.floor(tower.spent * Balance.SELL_REFUND)}`, Kit.colors.red, mine)
	Kit.setButton(parts.special, nil, nil, mine)

	if not panel.Visible then
		panel.Visible = true
		Kit.popIn(panel)
	end
	updateSpecial()
end

local function build()
	root = Kit.screen("TowerPanel", 2)
	panel = Kit.make("Frame", {
		Name = "Panel",
		Position = UDim2.fromOffset(12, 72),
		Size = UDim2.fromOffset(250, 496),
		BackgroundColor3 = Kit.colors.paper,
		Active = true,
		Visible = false,
		Parent = root,
	}, {
		Kit.corner(18),
		Kit.stroke(nil, 4),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(238, 230, 214)),
		}),
	})

	local function text(name, y, x, width, height, size)
		parts[name] = Kit.label({
			Text = "",
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, height),
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Left,
			RichText = true,
			Parent = panel,
		})
	end
	-- The close button takes the top right corner, the name sits beneath it.
	text("owner", 8, 100, 58, 84, 16)
	text("name", 94, 14, 224, 28, 20)
	parts.name.FontFace = Kit.fontBold
	Kit.button({
		Name = "Close",
		Text = "X",
		Color = Kit.colors.red,
		TextSize = 30,
		Size = UDim2.fromOffset(86, 86),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Parent = panel,
	}, function()
		Store.set("selection", nil)
	end)

	parts.pips = {}
	for i = 1, Heroes.CHAMPION do
		parts.pips[i] = Kit.make("Frame", {
			Position = UDim2.fromOffset(16 + (i - 1) * 57, 126),
			Size = UDim2.fromOffset(48, 14),
			Parent = panel,
		}, { Kit.corner(6), Kit.stroke(nil, 2) })
	end
	text("damage", 144, 16, 224, 24, 18)
	text("speed", 168, 16, 224, 24, 18)
	text("range", 192, 16, 224, 24, 18)

	parts.upgrade = Kit.button({
		Name = "Upgrade",
		Color = Kit.colors.green,
		Position = UDim2.fromOffset(10, 222),
		Size = UDim2.fromOffset(230, 86),
		Parent = panel,
	}, function()
		request("upgrade")
	end)
	parts.special = Kit.button({
		Name = "Special",
		Text = "",
		Color = Kit.colors.ink,
		Position = UDim2.fromOffset(10, 314),
		Size = UDim2.fromOffset(230, 86),
		Parent = panel,
	}, function()
		request("special")
	end)
	parts.fill = Kit.make(
		"Frame",
		{ Size = UDim2.fromScale(0, 1), Parent = parts.special },
		{ Kit.corner(16) }
	)
	parts.specialLabel = Kit.title({
		Text = "",
		TextSize = 21,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = parts.special,
	})
	parts.sell = Kit.button({
		Name = "Sell",
		Color = Kit.colors.red,
		Position = UDim2.fromOffset(10, 406),
		Size = UDim2.fromOffset(230, 82),
		Parent = panel,
	}, function()
		request("sell")
	end)
end

function TowerPanel.start()
	localId = Players.LocalPlayer.UserId
	build()
	Store.observe("run", refresh)
	Store.observe("selection", refresh)
	task.spawn(function()
		while true do
			task.wait(0.1)
			updateSpecial()
		end
	end)
end

return TowerPanel
