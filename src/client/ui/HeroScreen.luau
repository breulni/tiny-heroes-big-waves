-- YOUR HERO: level, talents and gear of each class. A tap learns a talent or puts gear on; the server decides both.
-- Everything here comes from playing, nothing is for sale.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Build = require(Shared.Build)
local Classes = require(Shared.config.Classes)
local Items = require(Shared.config.Items)
local Rarities = require(Shared.config.Rarities)
local Talents = require(Shared.config.Talents)
local Wardrobe = require(Shared.Wardrobe)
local Gear = require(Shared.models.Gear)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local HeroFigure = require(script.Parent.HeroFigure)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)

local HeroScreen = {}

local LEFT = 330
local GAP = 12
local TABS = 74
local ROWS = 4
local HEAD = 34
local DETAIL = 92
local SLOT_NAMES = { weapon = "Weapon", armor = "Armor", amulet = "Amulet" }
local WEAPON_VIEW = { yaw = 14, pitch = 4, zoom = 1.05, aspect = 1.4 }
local ARMOR_VIEW = { yaw = 24, pitch = 6, zoom = 1.1, aspect = 1.4, rise = -0.04 }

local view, left, tabs, side
local classId, page = Classes.FIRST, "talents"
local pictures: { [string]: ViewportFrame } = {}
local figureKey
local picked: string? -- the item the line at the bottom is about

local function stat(order: number, name: string, value: string)
	local row = ScreenUtil.box({
		Position = UDim2.new(0, 14, 1, -176 + order * 30),
		Size = UDim2.new(1, -28, 0, 28),
		ZIndex = 3,
		Parent = left,
	})
	ScreenUtil.line({
		Text = name,
		TextSize = 21,
		TextColor3 = Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(0.58, 1),
		ZIndex = 3,
		Parent = row,
	})
	ScreenUtil.line({
		Text = value,
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromScale(0.58, 0),
		Size = UDim2.fromScale(0.42, 1),
		ZIndex = 3,
		Parent = row,
	})
end

local function signed(now: number, before: number): string
	local share = math.floor((now / before - 1) * 100 + 0.5)
	return if share == 0 then "normal" elseif share > 0 then `+{share}%` else `{share}%`
end

local function renderHero(profile)
	local base, class = Classes.defs[classId], Build.class(profile, classId)
	local look = Wardrobe.outfit(profile, classId)
	local key = `{classId}/{look.weapon or ""}/{look.armor or ""}`
	local old = left:FindFirstChild("Figure")
	if old and key == figureKey then
		old.Parent = nil -- the same picture again
	else
		old = nil
	end
	Kit.clear(left)
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(1.7, 0.9),
		ImageColor3 = base.color,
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
				Size = UDim2.new(1, -8, 1, -272),
				ZIndex = 2,
				Parent = left,
			}, model, { yaw = 18, pitch = 5, zoom = 1.05, aspect = 0.95 })
			ModelView.sway(frame, turn, 14, 34)
			figureKey = key
		end
	end
	local level, xp, need = Build.level(Build.xp(profile, classId))
	ScreenUtil.line({
		Text = `{base.name}, level {level}`,
		FontFace = Kit.fontTitle,
		TextSize = 38,
		TextColor3 = base.color,
		Position = UDim2.new(0, 10, 1, -266),
		Size = UDim2.new(1, -20, 0, 44),
		ZIndex = 3,
		Parent = left,
	})
	local bar, set = Kit.bar({
		Position = UDim2.new(0, 14, 1, -216),
		Size = UDim2.new(1, -28, 0, 30),
		ZIndex = 3,
		Parent = left,
	}, Kit.colors.blue)
	bar.ZIndex = 3
	set(if need then xp / need else 1, if need then `{xp} / {need} XP` else "Highest level")
	stat(0, "Health", tostring(class.health))
	stat(1, "Damage", signed(class.attack.power, base.attack.power))
	stat(2, "Speed", signed(class.speed, base.speed))
	stat(
		3,
		class.skill.name,
		`every {string.gsub(string.format("%.1f", class.skill.cooldown), "%.0$", "")} s`
	)
	ScreenUtil.line({
		Text = if page == "talents"
			then "Gear and talents work in every battle."
			else "Win battles to find gear.",
		TextSize = 19,
		TextColor3 = Kit.colors.muted,
		Position = UDim2.new(0, 14, 1, -50),
		Size = UDim2.new(1, -28, 0, 40),
		ZIndex = 3,
		Parent = left,
	})
end

-- Talents -------------------------------------------------------------------------------------

local function talentCard(profile, parent: Frame, row: number, talent, free: number, color: Color3)
	local rank = Build.rank(profile, classId, talent.id)
	local open, full = Build.isOpen(profile, classId, talent.id), rank >= talent.max
	local lit = rank > 0
	local card = ScreenUtil.card({
		Name = talent.id,
		Position = UDim2.new(0, 0, (row - 1) / ROWS, (row - 1) * 2),
		Size = UDim2.new(1, 0, 1 / ROWS, -10),
		Parent = parent,
	}, if lit then color elseif open and free > 0 then Kit.colors.green else nil, full)
	ScreenUtil.line({
		Text = talent.name,
		TextSize = 25,
		TextColor3 = if open then Kit.colors.white else Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 5),
		Size = UDim2.new(1, -100, 0, 32),
		ZIndex = 3,
		Parent = card,
	})
	ScreenUtil.line({
		Text = if open then `{rank}/{talent.max}` else `needs {Talents.NEED[row]}`,
		TextSize = 25,
		TextColor3 = if full then Kit.colors.gold elseif lit then color else Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -92, 0, 5),
		Size = UDim2.fromOffset(80, 32),
		ZIndex = 3,
		Parent = card,
	})
	Kit.label({
		Text = talent.text,
		TextSize = 20,
		TextColor3 = if open then Kit.colors.text else Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(12, 38),
		Size = UDim2.new(1, -24, 1, -42),
		ZIndex = 3,
		Parent = card,
	})
	ScreenUtil.tap(card, function()
		if full then
			Toast.show(`{talent.name} is complete.`, Kit.colors.blue)
		elseif free < 1 then
			Toast.show("Win battles to level up. Every level gives a talent point.", Kit.colors.blue)
		elseif ScreenUtil.request("learnTalent", { classId = classId, talentId = talent.id }) then
			Sound.play("reward")
		end
	end)
end

local function renderTalents(profile)
	local free, total = Build.points(profile, classId)
	local color = Classes.defs[classId].color
	local tree = Talents.trees[classId]
	for index, branch in tree do
		local column = ScreenUtil.box({
			Name = branch.name,
			Position = UDim2.new((index - 1) / #tree, (index - 1) * GAP / #tree, 0, 0),
			Size = UDim2.new(1 / #tree, -GAP * (#tree - 1) / #tree, 1, -76),
			Parent = side,
		})
		ScreenUtil.line({
			Text = branch.name,
			FontFace = Kit.fontTitle,
			TextSize = 30,
			TextColor3 = Kit.colors.gold,
			Size = UDim2.new(1, 0, 0, HEAD),
			Parent = column,
		})
		local list = ScreenUtil.box({
			Position = UDim2.fromOffset(0, HEAD),
			Size = UDim2.new(1, 0, 1, -HEAD),
			Parent = column,
		})
		for row, talent in branch.talents do
			talentCard(profile, list, row, talent, free, color)
		end
	end
	ScreenUtil.line({
		Text = if free > 0
			then `{free} talent point{if free == 1 then "" else "s"} to spend`
			else "Every level gives one talent point",
		TextSize = 28,
		TextColor3 = if free > 0 then Kit.colors.gold else Kit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 6, 1, -68),
		Size = UDim2.new(1, -260, 0, 64),
		Parent = side,
	})
	local reset = Kit.button({
		Name = "Reset",
		Text = "START OVER",
		Color = Kit.colors.paperDark,
		TextSize = 25,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -4),
		Size = UDim2.fromOffset(230, 64),
		Parent = side,
	}, function()
		ScreenUtil.request("resetTalents", { classId = classId }, "All points are back. Choose again!")
	end)
	reset.Visible = total > free
end

-- Gear ----------------------------------------------------------------------------------------

local function pictureOf(id: string): ViewportFrame?
	local key = `{classId}/{id}`
	if pictures[key] then
		return pictures[key]
	end
	local def = Items.defs[id]
	local model
	if def.slot == "weapon" then
		model = Gear.weapon(classId, id)
		if model then
			model.WorldPivot = CFrame.identity
			model:PivotTo(CFrame.Angles(0, 0, math.rad(-62)))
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
		if def.slot == "weapon" then WEAPON_VIEW else ARMOR_VIEW
	)
	pictures[key] = picture
	return picture
end

local function itemCard(profile, parent: Frame, index: number, count: number, id: string)
	local def, level = Items.defs[id], Build.itemLevel(profile, id)
	local color = Rarities.defs[def.rarity].color
	local worn = Build.worn(profile, classId, def.slot) == id
	local chosen = picked == id
	local card = ScreenUtil.card({
		Name = id,
		Position = UDim2.new((index - 1) / count, (index - 1) * GAP / count, 0, 0),
		Size = UDim2.new(1 / count, -GAP * (count - 1) / count, 1, 0),
		ClipsDescendants = true,
		Parent = parent,
	}, if level > 0 then color else nil, chosen)
	if def.slot == "amulet" then
		Icons.create("amulet", 58, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			ZIndex = 2,
			Parent = card,
		}, if level > 0 then def.color else Kit.colors.gray)
	else
		local picture = pictureOf(id)
		if picture then
			picture.ImageColor3 = if level > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(70, 72, 84)
			picture.Position = UDim2.fromOffset(4, 2)
			picture.Size = UDim2.new(1, -8, 1, -32)
			picture.Parent = card
		end
	end
	ScreenUtil.line({
		Text = def.name,
		TextSize = 21,
		TextColor3 = if level > 0 then color:Lerp(Color3.new(1, 1, 1), 0.35) else Kit.colors.muted,
		Position = UDim2.new(0, 6, 1, -34),
		Size = UDim2.new(1, -12, 0, 30),
		ZIndex = 3,
		Parent = card,
	})
	if worn then
		Icons.create("check", 28, {
			Position = UDim2.fromOffset(6, 6),
			ZIndex = 4,
			Parent = card,
		}, Kit.colors.gold)
	end
	if level > 0 then
		ScreenUtil.line({
			Text = `Lv {level}`,
			TextSize = 19,
			TextColor3 = if worn then Kit.colors.gold else Kit.colors.text,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -60, 0, 4),
			Size = UDim2.fromOffset(52, 26),
			ZIndex = 4,
			Parent = card,
		})
	else
		Icons.create("lock", 26, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			ZIndex = 4,
			Parent = card,
		}, Kit.colors.muted)
	end
	ScreenUtil.tap(card, function()
		picked = id
		view.render()
	end)
end

-- The item that was tapped: what it does and the button to wear it.
local function detail(profile)
	local id = picked
	if not id then
		for _, slot in Items.SLOTS do
			id = id or Build.worn(profile, classId, slot)
		end
	end
	local bar = ScreenUtil.card({
		Name = "Detail",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.new(1, 0, 0, DETAIL - 8),
		Parent = side,
	})
	if not id then
		ScreenUtil.line({
			Text = "Win battles to find gear. Harder battles drop better gear.",
			TextSize = 26,
			TextColor3 = Kit.colors.muted,
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 1, 0),
			Parent = bar,
		})
		return
	end
	local def, level = Items.defs[id], Build.itemLevel(profile, id)
	local rarity = Rarities.defs[def.rarity]
	local worn = Build.worn(profile, classId, def.slot) == id
	local grade = if level < 1
		then "not found yet"
		elseif level < Items.MAX_LEVEL then `level {level}`
		else "top level"
	ScreenUtil.line({
		Text = `{def.name}, {string.lower(rarity.name)}, {grade}`,
		TextSize = 26,
		TextColor3 = rarity.color:Lerp(Color3.new(1, 1, 1), 0.3),
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.new(1, -236, 0, 34),
		Parent = bar,
	})
	ScreenUtil.line({
		Text = table.concat(Build.describe(Build.itemMod(id, math.max(level, 1))), ", "),
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(16, 42),
		Size = UDim2.new(1, -236, 0, 32),
		Parent = bar,
	})
	local button = Kit.button({
		Name = "Wear",
		Text = if level < 1 then "LOCKED" elseif worn then "TAKE OFF" else "WEAR",
		Color = if worn then Kit.colors.paperDark else Kit.colors.green,
		TextSize = 28,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 196, 1, -14),
		Parent = bar,
	}, function()
		ScreenUtil.request("equipItem", {
			classId = classId,
			slot = def.slot,
			itemId = if worn then nil else id,
		})
	end)
	if level < 1 then
		Kit.setButton(button, nil, Kit.colors.gray, false)
	end
end

local function renderGear(profile)
	for _, picture in pictures do
		picture.Parent = nil
	end
	Kit.clear(side)
	detail(profile)
	for index, slot in Items.SLOTS do
		local ids = {}
		for _, id in Items.ORDER do
			local def = Items.defs[id]
			if def.slot == slot and (not def.class or def.class == classId) then
				table.insert(ids, id)
			end
		end
		local row = ScreenUtil.box({
			Name = slot,
			Position = UDim2.new(0, 0, (index - 1) / #Items.SLOTS, -(index - 1) * DETAIL / #Items.SLOTS),
			Size = UDim2.new(1, 0, 1 / #Items.SLOTS, -DETAIL / #Items.SLOTS - 8),
			Parent = side,
		})
		ScreenUtil.line({
			Text = SLOT_NAMES[slot],
			TextSize = 22,
			TextColor3 = Kit.colors.gold,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(4, -4),
			Size = UDim2.new(1, 0, 0, 24),
			Parent = row,
		})
		local list = ScreenUtil.box({
			Position = UDim2.fromOffset(0, 22),
			Size = UDim2.new(1, 0, 1, -22),
			Parent = row,
		})
		for i, id in ids do
			itemCard(profile, list, i, #ids, id)
		end
	end
end

-- ---------------------------------------------------------------------------------------------

local function tab(
	index: number,
	count: number,
	text: string,
	active: boolean,
	dot: boolean,
	onClick: () -> ()
)
	local button = Kit.button({
		Name = text,
		Text = text,
		Color = if active then Kit.colors.orange else Kit.colors.paperDark,
		TextSize = 28,
		Position = UDim2.new((index - 1) / count, (index - 1) * GAP / count, 0, 0),
		Size = UDim2.new(1 / count, -GAP * (count - 1) / count, 1, -10),
		Parent = tabs,
	}, onClick)
	ScreenUtil.dot(button).Visible = dot
end

local function renderTabs(profile)
	Kit.clear(tabs)
	local count = #Classes.ORDER + 2
	for index, id in Classes.ORDER do
		tab(index, count, Classes.defs[id].name, id == classId, HeroScreen.waiting(profile, id), function()
			classId = id
			picked = nil
			view.render()
		end)
	end
	for index, name in { "talents", "gear" } do
		local text = if name == "talents" then "Talents" else "Gear"
		tab(#Classes.ORDER + index, count, text, name == page, false, function()
			page = name
			view.render()
		end)
	end
end

local function render()
	local profile = Store.get("profile")
	if not profile or not profile.stats then
		return
	end
	renderTabs(profile)
	renderHero(profile)
	if page == "gear" then
		renderGear(profile)
	else
		for _, picture in pictures do
			picture.Parent = nil
		end
		Kit.clear(side)
		renderTalents(profile)
	end
end

-- Does this hero (or any of them) have points to spend?
function HeroScreen.waiting(profile, id: string?): boolean
	for _, class in if id then { id } else Classes.ORDER do
		if (Build.points(profile, class)) > 0 then
			return true
		end
	end
	return false
end

-- from = the screen the close button goes back to, nil for the lobby
function HeroScreen.open(from: string?)
	view.back = from
	ScreenUtil.go("Hero")
end

local levels: { [string]: number }?
local function onProfile(profile)
	if not profile or not profile.stats then
		return
	end
	local before = levels
	levels = {}
	for _, id in Classes.ORDER do
		local level = Build.level(Build.xp(profile, id))
		levels[id] = level
		if before and level > before[id] then
			Sound.play("reward")
			Toast.show(`{Classes.defs[id].name} is level {level}! +1 talent point`, Kit.colors.gold)
		end
	end
end

function HeroScreen.start()
	view = ScreenUtil.stage("Hero", "Your hero", Kit.colors.orange)
	view.purse.Visible = false
	left = ScreenUtil.card({
		Name = "Hero",
		Size = UDim2.new(0, LEFT, 1, 0),
		ClipsDescendants = true,
		Parent = view.content,
	})
	local right = ScreenUtil.box({
		Name = "Side",
		Position = UDim2.fromOffset(LEFT + GAP, 0),
		Size = UDim2.new(1, -LEFT - GAP, 1, 0),
		Parent = view.content,
	})
	tabs = ScreenUtil.box({ Name = "Tabs", Size = UDim2.new(1, 0, 0, TABS), Parent = right })
	side = ScreenUtil.box({
		Name = "Page",
		Position = UDim2.fromOffset(0, TABS),
		Size = UDim2.new(1, 0, 1, -TABS),
		Parent = right,
	})
	view.start(render, function()
		local profile = Store.get("profile")
		classId = if profile and Classes.get(profile.class) then profile.class else Classes.FIRST
		figureKey, picked = nil, nil
	end, function()
		view.back = nil
		Kit.clear(left)
		for _, picture in pictures do
			picture:Destroy()
		end
		table.clear(pictures)
		Kit.clear(side)
	end)
	Store.observe("profile", onProfile)
end

return HeroScreen
