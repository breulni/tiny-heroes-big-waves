-- The hero hall: the chosen hero large on the left with its next step, the whole collection on the right.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local HeroStats = require(Shared.HeroStats)
local Store = require(script.Parent.Parent.Store)
local HeroDetails = require(script.Parent.HeroDetails)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local NewLooks = require(script.Parent.NewLooks)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)

local TeamScreen = {}

local LEFT = 400
local SHADOW = Color3.fromRGB(16, 16, 26)

local view, hall, side, body, teamLabel
local pool = ModelView.pool()
local focus = Heroes.ORDER[1]
local detail = false
local form: number? = nil -- form shown on the left, nil = the one the player has
local hallShows

local function toggleTeam(profile, heroId: string)
	local team = table.clone(profile.team or {})
	local index = table.find(team, heroId)
	if index then
		if #team <= 1 then
			Toast.show("Your team needs at least one defender.", Kit.colors.red)
			return
		end
		table.remove(team, index)
	else
		if #team >= (profile.teamSlots or Balance.TEAM_SIZE) then
			Toast.show("Your team is full. Remove a defender first.", Kit.colors.red)
			return
		end
		table.insert(team, heroId)
	end
	ScreenUtil.request("setTeam", { team = team })
end

-- What brings this hero further: progress 0..1, a sentence, a short version, and whether it can happen now.
local function nextStep(profile, heroId: string): (number, string, string, boolean)
	local rarity = Rarities.defs[Heroes.defs[heroId].rarity]
	local owned = profile.heroes and profile.heroes[heroId]
	if not owned then
		return 0, "Waits for you at the altar", "Not found yet", false
	elseif owned.champion then
		return 1, "Champion form unlocked", "Champion", false
	end
	local copies = owned.copies or 0
	local left = rarity.copies - copies
	if left > 0 then
		local word = if left == 1 then "copy" else "copies"
		return copies / rarity.copies,
			`{left} more {word} to unlock the Champion form`,
			`{left} more {word}`,
			false
	end
	local stars = profile.stars or 0
	if stars < rarity.stars then
		return stars / rarity.stars,
			`{rarity.stars - stars} more stars for the Champion form`,
			"Almost there",
			false
	end
	return 1, "The Champion form is ready", "Ready!", true
end

local function heroOf(profile, heroId: string)
	local def = Heroes.defs[heroId]
	local owned = profile.heroes and profile.heroes[heroId]
	return {
		id = heroId,
		def = def,
		color = Rarities.defs[def.rarity].color,
		owned = owned,
		skin = owned and owned.skin,
		trait = owned and owned.trait,
		form = form or (if owned and owned.champion then Heroes.CHAMPION else 1),
		shadow = SHADOW,
	}
end

-- The large hero. Kept while nothing about it changed, because it turns.
local function renderHall(hero)
	local key = `{hero.id}/{hero.form}/{hero.skin or ""}/{hero.owned ~= nil}`
	if key == hallShows then
		return
	end
	hallShows = key
	Kit.clear(hall)
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(1.9, 2),
		ImageColor3 = hero.color,
		ImageTransparency = if hero.owned then 0.25 else 0.55,
		Parent = hall,
	})
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(1.3, 0.35),
		ImageColor3 = hero.color:Lerp(Kit.colors.white, 0.3),
		ImageTransparency = 0.5,
		Parent = hall,
	})
	local model, turn = ModelView.hero({
		ImageColor3 = if hero.owned then Kit.colors.white else SHADOW,
		ZIndex = 2,
		Parent = hall,
	}, hero.id, hero.form, hero.skin, { aspect = LEFT / 264, pitch = 6, zoom = 1.08 })
	if model and turn then
		ModelView.sway(model, turn, 22, 24)
	end
end

local function renderSide(profile, hero)
	Kit.clear(side)
	local rarity = Rarities.defs[hero.def.rarity]
	ScreenUtil.line({
		Text = hero.def.name,
		FontFace = Kit.fontTitle,
		TextSize = 58,
		Position = UDim2.fromOffset(0, -14),
		Size = UDim2.new(1, 0, 0, 66),
		Parent = side,
	})
	ScreenUtil.line({
		Text = `{rarity.name}, {HeroStats.placeCost(hero.id, hero.trait)} coins to place`,
		TextSize = 23,
		TextColor3 = hero.color:Lerp(Kit.colors.white, 0.25),
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = side,
	})
	local progress, text, _, ready = nextStep(profile, hero.id)
	if ready then
		local unlock = Kit.button({
			Name = "Unlock",
			Text = `UNLOCK CHAMPION, {rarity.stars}`,
			Color = Kit.colors.orange,
			TextSize = 28,
			Position = UDim2.fromOffset(0, 84),
			Size = UDim2.new(1, 0, 0, 72),
			Parent = side,
		}, function()
			ScreenUtil.request(
				"unlockChampion",
				{ heroId = hero.id },
				`{hero.def.formNames[Heroes.CHAMPION]} unlocked!`
			)
		end)
		Icons.onButton(unlock, "star", 36)
	else
		local _, set = Kit.bar(
			{ Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, 0, 0, 22), Parent = side },
			if hero.owned and hero.owned.champion then Kit.colors.gold else hero.color
		)
		set(progress)
		ScreenUtil.line({
			Text = text,
			FontFace = Kit.font,
			TextSize = 22,
			Position = UDim2.fromOffset(0, 118),
			Size = UDim2.new(1, 0, 0, 30),
			Parent = side,
		})
	end
	local inTeam = table.find(profile.team or {}, hero.id) ~= nil
	local function button(index: number, name: string, color: Color3, onClick)
		Kit.button({
			Name = name,
			Text = name,
			Color = color,
			TextSize = 26,
			Position = UDim2.new((index - 1) * 0.5, (index - 1) * 5, 0, 164),
			Size = UDim2.new(0.5, -5, 0, 86),
			Parent = side,
		}, onClick)
	end
	if not hero.owned then
		button(1, "TO THE ALTAR", Kit.colors.purple, function()
			ScreenUtil.go("Summon")
		end)
	elseif inTeam then
		button(1, "REMOVE", Kit.colors.paperDark, function()
			toggleTeam(profile, hero.id)
		end)
	else
		button(1, "ADD TO TEAM", Kit.colors.green, function()
			toggleTeam(profile, hero.id)
		end)
	end
	button(2, if detail then "ALL DEFENDERS" else "DETAILS", Kit.colors.blue, function()
		detail = not detail
		form = nil
		view.render()
	end)
end

local function renderCollection(profile)
	local team = profile.team or {}
	for i, heroId in Heroes.ORDER do
		local def = Heroes.defs[heroId]
		local rarity = Rarities.defs[def.rarity]
		local owned = profile.heroes and profile.heroes[heroId]
		local column, row = (i - 1) % 4, (i - 1) // 4
		local card = ScreenUtil.card({
			Name = heroId,
			Position = UDim2.new(column * 0.25, column * 3, row * 0.5, row * 5),
			Size = UDim2.new(0.25, -9, 0.5, -5),
			ClipsDescendants = true,
			Parent = body,
		}, if owned then rarity.color else nil, heroId == focus)
		if owned then
			Scene.image("glow", {
				Position = UDim2.new(0.5, 0, 0, 96),
				Size = UDim2.new(1.7, 0, 0, 290),
				ImageColor3 = rarity.color,
				ImageTransparency = 0.45,
				Parent = card,
			})
		end
		pool.hero(
			{
				Name = "Card",
				Position = UDim2.fromOffset(2, 6),
				Size = UDim2.new(1, -4, 0, 166),
				ImageColor3 = if owned then Kit.colors.white else SHADOW,
				ZIndex = 2,
				Parent = card,
			},
			heroId,
			if owned and owned.champion then Heroes.CHAMPION else 1,
			owned and owned.skin,
			{
				aspect = 0.95,
				pitch = 7,
				zoom = 1.18,
			}
		)
		Scene.gradient({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 110),
			ZIndex = 3,
			Parent = card,
		}, { Kit.colors.ink }, { 1, 0.1, 0 })
		ScreenUtil.line({
			Text = def.name,
			TextSize = 24,
			Position = UDim2.new(0, 6, 1, -68),
			Size = UDim2.new(1, -12, 0, 32),
			ZIndex = 4,
			Parent = card,
		})
		local _, _, short, ready = nextStep(profile, heroId)
		ScreenUtil.line({
			Text = short,
			FontFace = Kit.font,
			TextSize = 20,
			TextColor3 = if ready or (owned and owned.champion) then Kit.colors.gold else Kit.colors.muted,
			Position = UDim2.new(0, 6, 1, -37),
			Size = UDim2.new(1, -12, 0, 28),
			ZIndex = 4,
			Parent = card,
		})
		if table.find(team, heroId) then
			local badge = Kit.make("Frame", {
				Name = "InTeam",
				Position = UDim2.fromOffset(8, 8),
				Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = Kit.colors.ink,
				ZIndex = 5,
				Parent = card,
			}, { Kit.corner(4), Kit.stroke(Kit.colors.crystal, 2) })
			Icons.create("check", 24, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Parent = badge,
			}, Kit.colors.crystal)
		elseif not owned then
			Icons.create(
				"lock",
				34,
				{ Position = UDim2.fromOffset(8, 8), ZIndex = 5, Parent = card },
				Kit.colors.gray
			)
		end
		if ready then
			local dot = ScreenUtil.dot(card)
			dot.Position = UDim2.new(1, -22, 0, 22)
			dot.ZIndex = 5
			dot.Visible = true
		end
		ScreenUtil.tap(card, function()
			focus, form = heroId, nil
			view.render()
		end)
	end
end

function TeamScreen.start()
	view = ScreenUtil.stage("Team", "Hall of Defenders", Kit.colors.blue)
	teamLabel = ScreenUtil.line({
		Name = "TeamCount",
		TextSize = 30,
		TextColor3 = Kit.colors.crystal,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -310, 0, 20),
		Size = UDim2.fromOffset(200, 44),
		Parent = view.root,
	})
	hall = ScreenUtil.box({ Name = "Hall", Size = UDim2.fromOffset(LEFT, 264), Parent = view.content })
	side = ScreenUtil.box({
		Name = "Side",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(LEFT, 250),
		ZIndex = 2,
		Parent = view.content,
	})
	body = ScreenUtil.box({
		Name = "Body",
		Position = UDim2.fromOffset(LEFT + 24, 0),
		Size = UDim2.new(1, -LEFT - 24, 1, 0),
		ZIndex = 2,
		Parent = view.content,
	})
	view.start(function()
		local profile = Store.get("profile")
		pool.park()
		Kit.clear(body)
		if not profile then
			Kit.label({ Text = "Loading your defenders...", Size = UDim2.fromScale(1, 1), Parent = body })
			return
		end
		local hero = heroOf(profile, focus)
		teamLabel.Text = `Team {#(profile.team or {})} / {profile.teamSlots or Balance.TEAM_SIZE}`
		renderHall(hero)
		renderSide(profile, hero)
		if detail then
			HeroDetails.render(body, pool, profile, hero, function(index)
				form = index
				view.render()
			end)
		else
			renderCollection(profile)
		end
	end, function()
		detail, form = false, nil
		NewLooks.seen(false)
		local profile = Store.get("profile")
		focus = profile and profile.team and profile.team[1] or Heroes.ORDER[1]
		-- A hero that can grow right now goes first.
		for _, heroId in Heroes.ORDER do
			local _, _, _, ready = nextStep(profile or {}, heroId)
			if ready then
				focus = heroId
			end
		end
	end)
end

return TeamScreen
