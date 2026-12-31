-- The wardrobe: weapons and armor of the player's own heroes. Tap a card to try it on, the big button wears or buys it.
-- Everything is looks only, and everything can be had without Robux.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Classes = require(Shared.config.Classes)
local Finishes = require(Shared.config.Finishes)
local Looks = require(Shared.config.Looks)
local Wardrobe = require(Shared.Wardrobe)
local Build = require(Shared.Build)
local Items = require(Shared.config.Items)
local Gear = require(Shared.models.Gear)
local Store = require(script.Parent.Parent.Store)
local HeroFigure = require(script.Parent.HeroFigure)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local NewLooks = require(script.Parent.NewLooks)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local WardrobeScreen = {}

local LEFT = 370
local GAP = 14
local TABS = 74
local COLUMNS = 4
local ACTION = 88
local STANDARD = {
	weapon = { Warrior = "Iron Greatsword", Paladin = "Oath Hammer", Mage = "Oak Staff", Ranger = "Oak Bow" },
	armor = { Warrior = "Plate Armor", Paladin = "White Plate", Mage = "Blue Robe", Ranger = "Leather Hood" },
}
local PLAIN = Color3.fromRGB(120, 124, 138)
local WEAPON_VIEW = { yaw = 14, pitch = 4, zoom = 1.08, aspect = 1.15 }
local ARMOR_VIEW = { yaw = 24, pitch = 6, zoom = 1.1, aspect = 1.15, rise = -0.04 }

local view, left, tabs, grid
local classId, slot = Classes.FIRST, "weapon"
local tried: { [string]: any } = {} -- [slot] = look id, or false for the standard gear
local pictures: { [string]: ViewportFrame } = {} -- cards are redrawn often, their pictures are made once
local figureKey

local function worn(profile)
	return profile.wear and profile.wear[classId] or {}
end

-- What the hero wears in the picture: what you try on goes over what you wear.
local function shown(profile)
	local look = {}
	for _, name in Looks.SLOTS do
		local id = tried[name]
		if id == nil then
			id = worn(profile)[name]
		end
		look[name] = id or Build.worn(profile, classId, name)
	end
	return look
end

-- What shows without a look: the gear that was won, or the standard outfit.
local function plain(profile): (string, string?)
	local id = Build.worn(profile, classId, slot)
	return if id then Items.defs[id].name else STANDARD[slot][classId], id
end

local function colorOf(id: string?): Color3
	local def = Wardrobe.visible(id)
	return if def then Finishes[def.finish].edge else PLAIN
end

local function pictureOf(id: string?): ViewportFrame?
	local key = `{classId}/{slot}/{id or ""}`
	local known = pictures[key]
	if known then
		return known
	end
	local model
	if slot == "weapon" then
		model = Gear.weapon(classId, id)
		if model then
			model.WorldPivot = CFrame.identity
			-- standing at a slant it fills the card; the standard sword hangs with its point down
			local up = if id == nil and classId == "Warrior" then math.pi else 0
			model:PivotTo(CFrame.Angles(0, 0, math.rad(-38) + up))
		end
	else
		model = Gear.sample(classId, id)
	end
	if not model then
		return nil
	end
	local picture = ModelView.create(
		{ ZIndex = 2, Ambient = Color3.fromRGB(170, 172, 190) },
		model,
		if slot == "weapon" then WEAPON_VIEW else ARMOR_VIEW
	)
	pictures[key] = picture
	return picture
end

local function status(card: Frame, profile, id: string?)
	local def = id and Looks.defs[id]
	local area = {
		Position = UDim2.new(0, 6, 1, -32),
		Size = UDim2.new(1, -12, 0, 26),
		ZIndex = 3,
		Parent = card,
	}
	local function text(value: string, color: Color3)
		area.Text, area.TextSize, area.TextColor3 = value, 21, color
		ScreenUtil.line(area)
	end
	if worn(profile)[slot] == id then
		text("Wearing", Kit.colors.gold)
	elseif not def or not id or Wardrobe.owns(profile, id) then
		text("Yours", Kit.colors.green)
	elseif def.goal then
		local now, need = Wardrobe.progress(profile, id)
		local bar, set = Kit.bar(area, Kit.colors.blue)
		set(now / need, `{now} / {need}`)
		bar.ZIndex = 3
	else
		Icons.row(area, "star", 24, { Text = tostring(def.stars), FontFace = Kit.fontBold, TextSize = 24 })
	end
end

local function card(profile, order: number, id: string?)
	local def = id and Looks.defs[id]
	local gearName, gearId = plain(profile)
	local chosen = shown(profile)[slot] == (id or gearId)
	local color = colorOf(id or gearId)
	local frame = ScreenUtil.card({
		Name = id or "Standard",
		LayoutOrder = order,
		ClipsDescendants = true,
		Parent = grid,
	}, color, chosen)
	Scene.image("glow", {
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(230, 180),
		ImageColor3 = color,
		ImageTransparency = if chosen then 0.25 else 0.6,
		Parent = frame,
	})
	local picture = pictureOf(id or gearId)
	if picture then
		picture.Position = UDim2.fromOffset(4, 4)
		picture.Size = UDim2.new(1, -8, 0, 118)
		picture.Parent = frame
	end
	ScreenUtil.line({
		Text = if def then def.name else gearName,
		TextSize = 22,
		Position = UDim2.fromOffset(6, 120),
		Size = UDim2.new(1, -12, 0, 28),
		ZIndex = 3,
		Parent = frame,
	})
	status(frame, profile, id)
	if id and (Store.get("newLooks") or {})[id] then
		local dot = ScreenUtil.dot(frame)
		dot.Position = UDim2.new(1, -20, 0, 20)
		dot.Visible = true
	end
	ScreenUtil.tap(frame, function()
		tried[slot] = id or false
		view.render()
	end)
end

-- The one thing you can do with the look you are trying on.
local function action(profile, id: string?)
	local def = id and Looks.defs[id]
	local text, color, enabled = "WEAR", Kit.colors.green, true
	if worn(profile)[slot] == id then
		text, color, enabled = "WEARING", Kit.colors.gray, false
	elseif def and id and not Wardrobe.owns(profile, id) then
		if def.goal then
			text, color, enabled = string.upper(Wardrobe.goalText(id)), Kit.colors.gray, false
		else
			enabled = (profile.stars or 0) >= def.stars
			text = if enabled then `BUY, {def.stars} STARS` else `{def.stars} STARS NEEDED`
			color = if enabled then Kit.colors.orange else Kit.colors.gray
		end
	end
	local button = Kit.button({
		Name = "Action",
		Text = text,
		Color = color,
		TextSize = 30,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.new(1, -24, 0, ACTION),
		ZIndex = 4,
		Parent = left,
	}, function()
		if def and not Wardrobe.owns(profile, id) then
			if not ScreenUtil.request("buyLook", { id = id }, `{def.name} is yours!`) then
				return
			end
		end
		ScreenUtil.request("wearLook", { classId = classId, slot = slot, id = id })
	end)
	if not enabled then
		Kit.setButton(button, nil, color, false)
	end
end

local function renderHero(profile)
	local look = shown(profile)
	local gearName, gearId = plain(profile)
	local id = if look[slot] == gearId then nil else look[slot]
	local key = `{classId}/{look.weapon or ""}/{look.armor or ""}`
	local old = left:FindFirstChild("Figure")
	if old and key == figureKey then
		old.Parent = nil -- the same picture again
	else
		old = nil
	end
	Kit.clear(left)
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(1.7, 1),
		ImageColor3 = colorOf(id or gearId),
		ImageTransparency = 0.4,
		Parent = left,
	})
	if old then
		old.Parent = left
	else
		local model = HeroFigure.build(classId, look)
		if model then
			local frame, turn = ModelView.create({
				Name = "Figure",
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.new(1, -8, 1, -ACTION - 74),
				ZIndex = 2,
				Parent = left,
			}, model, { yaw = 18, pitch = 5, zoom = 1.05, aspect = 0.95 })
			ModelView.sway(frame, turn, 14, 34)
			figureKey = key
		end
	end
	ScreenUtil.line({
		Text = if id then Looks.defs[id].name else gearName,
		FontFace = Kit.fontTitle,
		TextSize = 38,
		Position = UDim2.new(0, 10, 1, -ACTION - 66),
		Size = UDim2.new(1, -20, 0, 46),
		ZIndex = 3,
		Parent = left,
	})
	action(profile, id)
end

local function tab(index: number, count: number, text: string, active: boolean, onClick: () -> ())
	return Kit.button({
		Name = text,
		Text = text,
		Color = if active then Kit.colors.orange else Kit.colors.paperDark,
		TextSize = 28,
		Position = UDim2.new((index - 1) / count, (index - 1) * GAP / count, 0, 0),
		Size = UDim2.new(1 / count, -GAP * (count - 1) / count, 1, -10),
		Parent = tabs,
	}, onClick)
end

local function renderTabs()
	Kit.clear(tabs)
	local choices = {}
	for _, id in Classes.ORDER do
		if Classes.get(id) then
			table.insert(choices, {
				Classes.defs[id].name,
				id == classId,
				function()
					classId, tried = id, {}
					view.render()
				end,
			})
		end
	end
	for _, name in Looks.SLOTS do
		table.insert(choices, {
			if name == "weapon" then "Weapons" else "Armor",
			name == slot,
			function()
				slot = name
				view.render()
			end,
		})
	end
	for index, choice in choices do
		tab(index, #choices, choice[1], choice[2], choice[3])
	end
end

local shownList
local function render()
	local profile = Store.get("profile")
	if not profile or not profile.stats then
		return
	end
	renderTabs()
	renderHero(profile)
	-- Another list starts at the top, the same list stays where it was.
	local list = `{classId}/{slot}`
	local at = if list == shownList then grid.CanvasPosition else Vector2.zero
	shownList = list
	for _, picture in pictures do
		picture.Parent = nil
	end
	Kit.clear(grid)
	card(profile, 0, nil)
	for order, id in Looks.ORDER do
		local def = Looks.defs[id]
		if def.class == classId and def.slot == slot then
			-- what you have first, then what you can earn, then what you can buy
			local group = if Wardrobe.owns(profile, id) then 0 elseif def.goal then 1000 else 2000
			card(profile, group + order, id)
		end
	end
	task.defer(function()
		grid.CanvasPosition = at
	end)
end

-- from = the screen the close button goes back to, nil for the lobby
function WardrobeScreen.open(from: string?)
	view.back = from
	ScreenUtil.go("Wardrobe")
end

function WardrobeScreen.start()
	view = ScreenUtil.stage("Wardrobe", "Wardrobe", Kit.colors.purple)
	left = ScreenUtil.card({
		Name = "Hero",
		Size = UDim2.new(0, LEFT, 1, 0),
		ClipsDescendants = true,
		Parent = view.content,
	})
	local side = ScreenUtil.box({
		Name = "Side",
		Position = UDim2.fromOffset(LEFT + GAP, 0),
		Size = UDim2.new(1, -LEFT - GAP, 1, 0),
		Parent = view.content,
	})
	tabs = ScreenUtil.box({ Name = "Tabs", Size = UDim2.new(1, 0, 0, TABS), Parent = side })
	grid = Kit.scroll({
		Name = "Looks",
		Position = UDim2.fromOffset(0, TABS),
		Size = UDim2.new(1, 0, 1, -TABS),
		Parent = side,
	})
	Kit.make("UIGridLayout", {
		CellSize = UDim2.new(1 / COLUMNS, -14, 0, 186),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	Kit.padding(3).Parent = grid
	view.start(render, function()
		local profile = Store.get("profile")
		classId = if profile and Classes.get(profile.class) then profile.class else Classes.FIRST
		tried, figureKey, shownList = {}, nil, nil
	end, function()
		view.back = nil
		Kit.clear(left)
		for _, picture in pictures do
			picture:Destroy()
		end
		table.clear(pictures)
		Kit.clear(grid)
		NewLooks.seen(true)
	end)
end

return WardrobeScreen
