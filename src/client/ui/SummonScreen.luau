-- The altar: what a summon costs, every chance on screen, and the way into the ritual. The server picks the hero.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local Ritual = require(script.Parent.Ritual)
local RuneCircle = require(script.Parent.RuneCircle)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local SummonScreen = {}

local LEFT = 450
local DIM = Color3.fromRGB(70, 72, 92)

local view, altar, odds, controls
local altarHero
local showLucky = false
local pool = ModelView.pool()

local function profileNow()
	return Store.get("profile") or {}
end

local function affordable(kind: string): boolean
	local profile = profileNow()
	if kind == "free" then
		return (profile.freeSummons or 0) > 0
	end
	return (profile.stars or 0) >= Rarities.SUMMON_COST
		and (kind ~= "lucky" or (profile.luckyTickets or 0) >= 1)
end

-- kind: "normal" | "lucky" | "free". onClose runs once the player has seen the hero. Returns false when refused.
function SummonScreen.summon(kind: string, onClose: (() -> ())?): boolean
	local ok, result = ScreenUtil.request("summon", { lucky = kind == "lucky", free = kind == "free" or nil })
	if not ok or type(result) ~= "table" then
		return false
	end
	-- Not inside the button callback, so the button is free while the ritual runs.
	task.spawn(Ritual.play, result, {
		onClose = onClose,
		again = {
			text = if kind == "lucky" then "AGAIN WITH A TICKET" else `AGAIN, {Rarities.SUMMON_COST} STARS`,
			can = function()
				return kind ~= "free" and affordable(kind)
			end,
			act = function()
				SummonScreen.summon(kind, onClose)
			end,
		},
	})
	return true
end

local function heroesOf(rarityId: string): { string }
	local list = {}
	for _, heroId in Heroes.ORDER do
		if Heroes.defs[heroId].rarity == rarityId then
			table.insert(list, heroId)
		end
	end
	return list
end

local function renderOdds()
	pool.park()
	Kit.clear(odds)
	local profile = profileNow()
	local current = Rarities.current(if showLucky then Rarities.LUCKY_ODDS else Rarities.ODDS, profile.pity)
	for i, lucky in { false, true } do
		local isSelected = lucky == showLucky
		Kit.button({
			Text = if lucky then "Lucky chances" else "Normal chances",
			Color = if isSelected then Kit.colors.purple else Kit.colors.paperDark,
			TextColor3 = if isSelected then Kit.colors.white else Kit.colors.muted,
			TextSize = 25,
			Size = UDim2.new(0.5, -5, 0, 74),
			Position = UDim2.new((i - 1) * 0.5, (i - 1) * 5, 0, 0),
			Parent = odds,
		}, function()
			showLucky = lucky
			view.render()
		end)
	end
	for i, rarityId in Rarities.ORDER do
		local rarity = Rarities.defs[rarityId]
		local row = ScreenUtil.card({
			Size = UDim2.new(1, 0, 0, 100),
			Position = UDim2.fromOffset(0, 84 + (i - 1) * 107),
			ClipsDescendants = true,
			Parent = odds,
		}, rarity.color)
		Kit.title({
			Text = ScreenUtil.percent(current[rarityId]),
			TextSize = 42,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(18, 8),
			Size = UDim2.fromOffset(170, 48),
			Parent = row,
		})
		Kit.label({
			Text = rarity.name,
			FontFace = Kit.fontBold,
			TextSize = 25,
			TextColor3 = rarity.color:Lerp(Kit.colors.white, 0.25),
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(18, 56),
			Size = UDim2.fromOffset(170, 32),
			Parent = row,
		})
		local heroes = heroesOf(rarityId)
		for index, heroId in heroes do
			local owned = profile.heroes and profile.heroes[heroId]
			local cell = ScreenUtil.box({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12 - (#heroes - index) * 100, 0, 0),
				Size = UDim2.fromOffset(96, 100),
				Parent = row,
			})
			Scene.image("glow", {
				Position = UDim2.fromScale(0.5, 0.45),
				Size = UDim2.fromOffset(150, 130),
				ImageColor3 = rarity.color,
				ImageTransparency = 0.5,
				Parent = cell,
			})
			pool.hero({
				Name = "Odds",
				Size = UDim2.new(1, 0, 0, 78),
				Position = UDim2.fromOffset(0, 2),
				ImageColor3 = if owned then Kit.colors.white else DIM,
				Parent = cell,
			}, heroId, 1, nil, { aspect = 1.2, zoom = 1.1 })
			Kit.title({
				Text = ScreenUtil.percent(current[rarityId] / #heroes),
				TextSize = 21,
				Position = UDim2.fromOffset(0, 74),
				Size = UDim2.new(1, 0, 0, 24),
				ZIndex = 3,
				Parent = cell,
			})
		end
	end
end

-- The rarest hero that is still missing waits above the altar as a shadow.
local function wanted(profile): (string, boolean)
	for i = #Heroes.ORDER, 1, -1 do
		local heroId = Heroes.ORDER[i]
		if not (profile.heroes and profile.heroes[heroId]) then
			return heroId, true
		end
	end
	return Heroes.ORDER[#Heroes.ORDER], false
end

local function renderAltar()
	local heroId, missing = wanted(profileNow())
	local key = `{heroId}{missing}`
	if key == altarHero then
		return
	end
	altarHero = key
	Kit.clear(altar)
	local color = Rarities.defs[Heroes.defs[heroId].rarity].color
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.7, 1.7),
		ImageColor3 = color,
		ImageTransparency = 0.45,
		Parent = altar,
	})
	local circle = RuneCircle.create(
		{ Position = UDim2.fromScale(0.5, 0.5), Parent = altar },
		318,
		color:Lerp(Kit.colors.gold, 0.35)
	)
	circle.idle()
	local hero, turn = ModelView.hero({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.05, 0.86),
		ImageColor3 = if missing then Color3.fromRGB(12, 10, 18) else Kit.colors.white,
		ZIndex = 2,
		Parent = altar,
	}, heroId, if missing then 1 else 3, nil, { aspect = 1.7 })
	if hero and turn then
		ModelView.sway(hero, turn, 20, 24)
	end
end

local function price(button: TextButton, ticket: boolean)
	button.TextYAlignment = Enum.TextYAlignment.Top
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 12), Parent = button })
	local row = Icons.row(
		{ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 38), Parent = button },
		"star",
		34,
		{ Text = tostring(Rarities.SUMMON_COST), FontFace = Kit.fontBold, TextSize = 31 }
	)
	if ticket then
		Icons.create("ticket", 36, { LayoutOrder = 3, Parent = row })
	end
end

local function renderControls()
	Kit.clear(controls)
	local profile = profileNow()
	local pity = profile.pity or 0
	local left = Rarities.PITY - pity
	local _, setPity = Kit.bar(
		{ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 36), Parent = controls },
		Rarities.defs.epic.color
	)
	setPity(
		pity / Rarities.PITY,
		if left > 0
			then `Epic or better guaranteed within {left + 1} summons`
			else "Next summon: Epic or better, guaranteed!"
	)

	if affordable("free") then
		-- Same rule as the server: the lowest rarity that still has a hero this player misses.
		for _, rarityId in Rarities.ORDER do
			local missing = 0
			for _, heroId in heroesOf(rarityId) do
				missing += if profile.heroes and profile.heroes[heroId] then 0 else 1
			end
			if missing > 0 then
				setPity(1, `100% a new {Rarities.defs[rarityId].name} hero`)
				break
			end
		end
		local free = Kit.button({
			Name = "Free",
			Text = "FREE HERO",
			Color = Kit.colors.orange,
			TextSize = 46,
			Position = UDim2.fromOffset(0, 52),
			Size = UDim2.new(1, 0, 0, 104),
			Parent = controls,
		}, function()
			SummonScreen.summon("free")
		end)
		Icons.onButton(free, "summon", 54)
		return
	end
	local normal = Kit.button({
		Name = "Summon",
		Text = "SUMMON",
		Color = Kit.colors.orange,
		TextSize = 34,
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(0.5, -6, 0, 104),
		Parent = controls,
	}, function()
		showLucky = false
		SummonScreen.summon("normal")
	end)
	price(normal, false)
	Kit.setButton(normal, nil, nil, affordable("normal"))
	local lucky = Kit.button({
		Name = "Lucky",
		Text = "LUCKY",
		Color = Kit.colors.purple,
		TextSize = 34,
		Position = UDim2.new(0.5, 6, 0, 52),
		Size = UDim2.new(0.5, -6, 0, 104),
		Parent = controls,
	}, function()
		showLucky = true
		SummonScreen.summon("lucky")
	end)
	price(lucky, true)
	Kit.setButton(lucky, nil, nil, affordable("lucky"))
end

function SummonScreen.start()
	view = ScreenUtil.stage("Summon", "Summoning Altar", Kit.colors.purple, true)
	altar = ScreenUtil.box({
		Name = "Altar",
		Position = UDim2.fromOffset(60, 4),
		Size = UDim2.fromOffset(330, 330),
		Parent = view.content,
	})
	controls = ScreenUtil.box({
		Name = "Controls",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(LEFT, 160),
		Parent = view.content,
	})
	odds = ScreenUtil.box({
		Name = "Odds",
		Position = UDim2.fromOffset(LEFT + 26, 0),
		Size = UDim2.new(1, -LEFT - 26, 1, 0),
		Parent = view.content,
	})
	view.start(function()
		renderAltar()
		renderOdds()
		renderControls()
	end, function()
		showLucky = false
	end)
end

return SummonScreen
