-- The hero collection, the team and everything you can do with one hero.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Skins = require(Shared.config.Skins)
local Traits = require(Shared.config.Traits)
local HeroStats = require(Shared.HeroStats)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Icons = require(script.Parent.Icons)

local TeamScreen = {}

local view, body
local detail: string? = nil

local function teamOf(profile): { string }
	return table.clone(profile.team or {})
end

local function toggleTeam(profile, heroId: string)
	local team = teamOf(profile)
	local index = table.find(team, heroId)
	local Toast = require(script.Parent.Toast)
	if index then
		if #team <= 1 then
			Toast.show("Your team needs at least one hero.", Kit.colors.red)
			return
		end
		table.remove(team, index)
	else
		if #team >= (profile.teamSlots or Balance.TEAM_SIZE) then
			Toast.show("Your team is full. Remove a hero first.", Kit.colors.red)
			return
		end
		table.insert(team, heroId)
	end
	ScreenUtil.request("setTeam", { team = team })
end

local function show(heroId: string?)
	detail = heroId
	view.render()
end

local function skinOf(profile, heroId: string): string?
	local owned = profile.heroes and profile.heroes[heroId]
	return owned and owned.skin
end

local function heroButton(props: Kit.Props, heroId: string, color: Color3): TextButton
	props.Text = ""
	props.Color = color
	return Kit.button(props, function()
		show(heroId)
	end)
end

local function renderGrid(profile)
	local team = teamOf(profile)
	local slots = profile.teamSlots or Balance.TEAM_SIZE
	Kit.label({
		Text = `Team {#team}/{slots}`,
		FontFace = Kit.fontBold,
		TextSize = 26,
		Size = UDim2.fromOffset(220, 100),
		Parent = body,
	})
	for i = 1, slots do
		local heroId = team[i]
		local position = UDim2.fromOffset(232 + (i - 1) * 112, 0)
		local def = heroId and Heroes.get(heroId)
		if def then
			local tile = heroButton(
				{ Size = UDim2.fromOffset(100, 100), Position = position, Parent = body },
				heroId,
				Rarities.defs[def.rarity].color
			)
			ScreenUtil.heroIcon(
				{ Size = UDim2.fromOffset(88, 88), Position = UDim2.fromOffset(6, 6), Parent = tile },
				heroId,
				1,
				skinOf(profile, heroId)
			)
		else
			local empty =
				ScreenUtil.card({ Size = UDim2.fromOffset(100, 100), Position = position, Parent = body })
			Kit.label({ Text = "Empty", TextTransparency = 0.4, Size = UDim2.fromScale(1, 1), Parent = empty })
		end
	end

	for i, heroId in Heroes.ORDER do
		local def = Heroes.defs[heroId]
		local rarity = Rarities.defs[def.rarity]
		local owned = profile.heroes and profile.heroes[heroId]
		local card = heroButton({
			Name = heroId,
			Size = UDim2.fromOffset(246, 192),
			Position = UDim2.fromOffset(((i - 1) % 4) * 258, 112 + math.floor((i - 1) / 4) * 202),
			Parent = body,
		}, heroId, if owned then rarity.color else Kit.colors.gray)
		ScreenUtil.heroIcon(
			{ Size = UDim2.fromOffset(112, 112), Position = UDim2.fromOffset(67, 8), Parent = card },
			heroId,
			if owned and owned.champion then Heroes.CHAMPION else 1,
			owned and owned.skin,
			not owned
		)
		Kit.title({
			Text = def.name,
			TextSize = 22,
			Position = UDim2.fromOffset(4, 122),
			Size = UDim2.new(1, -8, 0, 36),
			Parent = card,
		})
		if not owned then
			Icons.create("lock", 40, { Position = UDim2.new(1, -48, 0, 8), ZIndex = 3, Parent = card })
		end
		local status = if not owned
			then "Summon to unlock"
			elseif table.find(team, heroId) then `{rarity.name} - In team`
			else rarity.name
		Kit.title({
			Text = status,
			TextSize = 18,
			Position = UDim2.fromOffset(4, 158),
			Size = UDim2.new(1, -8, 0, 28),
			Parent = card,
		})
	end
end

local function statText(form): string
	local lines = {
		`{math.floor(form.damage + 0.5)} damage every {string.format("%.2g", form.interval)}s`,
		`Range {math.floor(form.range + 0.5)}`,
	}
	local extra = {}
	if form.targets and form.targets > 1 then
		table.insert(extra, `{form.targets} targets`)
	end
	if form.splash then
		table.insert(extra, `splash {form.splash}`)
	end
	if form.cone then
		table.insert(extra, "cone")
	end
	if form.slow then
		table.insert(extra, `slow {math.floor(form.slow * 100 + 0.5)}%`)
	end
	if form.pull then
		table.insert(extra, `pull {form.pull}`)
	end
	if form.root then
		table.insert(extra, `root {form.root}s`)
	end
	if form.stun then
		table.insert(extra, `stun {form.stun}s`)
	end
	if form.burn then
		table.insert(extra, `burn {form.burn}/s`)
	end
	if form.armorBonus then
		table.insert(extra, `x{form.armorBonus} vs armor`)
	end
	if #extra > 0 then
		table.insert(lines, table.concat(extra, ", "))
	end
	return table.concat(lines, "\n")
end

local function box(x: number): Frame
	return ScreenUtil.card({
		Size = UDim2.fromOffset(332, 206),
		Position = UDim2.fromOffset(x, 308),
		Parent = body,
	})
end

local function text(
	parent: Instance,
	content: string,
	y: number,
	height: number,
	size: number?,
	bold: boolean?
)
	Kit.label({
		Text = content,
		TextSize = size or 18,
		FontFace = if bold then Kit.fontBold else Kit.font,
		Position = UDim2.fromOffset(8, y),
		Size = UDim2.new(1, -16, 0, height),
		Parent = parent,
	})
end

local function action(parent: Instance, label: string, color: Color3, y: number, onClick): TextButton
	return Kit.button({
		Text = label,
		Color = color,
		TextSize = 22,
		Size = UDim2.new(1, -20, 0, 70),
		Position = UDim2.fromOffset(10, y),
		Parent = parent,
	}, onClick)
end

local function renderChampion(profile, heroId: string, owned)
	local parent = box(0)
	local rarity = Rarities.defs[Heroes.defs[heroId].rarity]
	text(parent, "Champion form", 6, 30, 22, true)
	if owned.champion then
		text(parent, "Unlocked! Evolve this hero at level 3 during a run.", 44, 90, 20)
		return
	end
	local copies = owned.copies or 0
	text(parent, `Copies {copies}/{rarity.copies}\nCost {rarity.stars} stars`, 42, 56, 20)
	text(parent, "Extra copies come from summons.", 100, 26)
	local ready = copies >= rarity.copies and (profile.stars or 0) >= rarity.stars
	local button = action(parent, "Unlock Champion", Kit.colors.gold, 130, function()
		ScreenUtil.request("unlockChampion", { heroId = heroId })
	end)
	Kit.setButton(button, nil, nil, ready)
end

local function renderTrait(profile, heroId: string, owned)
	local parent = box(344)
	local trait = owned.trait and Traits.defs[owned.trait]
	text(parent, if trait then `Trait: {trait.name}` else "Trait: none yet", 4, 28, 22, true)
	text(parent, if trait then trait.text else "Reroll to get a small bonus.", 34, 26)
	text(
		parent,
		`{table.concat(Traits.ORDER, ", ")}: equal chance, {ScreenUtil.percent(100 / #Traits.ORDER)} each.`,
		62,
		66
	)
	local tokens = profile.rerollTokens or 0
	local label = if tokens > 0
		then `Reroll: 1 token ({tokens} left)`
		else `Reroll: {Traits.REROLL_STARS} stars`
	local button = action(parent, label, Kit.colors.purple, 130, function()
		ScreenUtil.request("rerollTrait", { heroId = heroId })
	end)
	Kit.setButton(button, nil, nil, tokens > 0 or (profile.stars or 0) >= Traits.REROLL_STARS)
end

local function renderTeamAndSkin(profile, heroId: string, owned)
	local parent = box(688)
	local inTeam = table.find(profile.team or {}, heroId) ~= nil
	action(
		parent,
		if inTeam then "Remove from team" else "Add to team",
		if inTeam then Kit.colors.red else Kit.colors.green,
		8,
		function()
			toggleTeam(profile, heroId)
		end
	)
	text(parent, "Skin", 76, 28, 20, true)
	local options = { false }
	for _, skinId in Skins.ORDER do
		local skin = Skins.defs[skinId]
		if skin.kind == "hero" and skin.heroId == heroId and profile.skins and profile.skins[skinId] then
			table.insert(options, skinId)
		end
	end
	if #options == 1 then
		text(parent, "No skins yet. Find them in the Shop and the Pass.", 110, 70)
		return
	end
	local width = (312 - (#options - 1) * 6) / #options
	for i, option in options do
		local skinId = option or nil
		local isSelected = owned.skin == skinId
		Kit.button({
			Text = if skinId then Skins.defs[skinId].name else "Default",
			Color = if isSelected then Kit.colors.green else Kit.colors.blue,
			TextSize = 18,
			Size = UDim2.fromOffset(width, 76),
			Position = UDim2.fromOffset(10 + (i - 1) * (width + 6), 110),
			Parent = parent,
		}, function()
			if not isSelected then
				ScreenUtil.request("equipSkin", { heroId = heroId, skinId = skinId })
			end
		end)
	end
end

local function renderDetail(profile, heroId: string)
	local def = Heroes.defs[heroId]
	local rarity = Rarities.defs[def.rarity]
	local owned = profile.heroes and profile.heroes[heroId]

	Kit.button({ Text = "Back", Size = UDim2.fromOffset(110, 60), Parent = body }, function()
		show(nil)
	end)
	Kit.title({
		Text = `{def.name} - {rarity.name}`,
		TextColor3 = rarity.color,
		TextSize = 28,
		Position = UDim2.fromOffset(122, 0),
		Size = UDim2.fromOffset(350, 56),
		Parent = body,
	})
	Kit.label({
		Text = `{def.blurb} Costs {HeroStats.placeCost(heroId, owned and owned.trait)} coins to place.`,
		TextSize = 19,
		Position = UDim2.fromOffset(484, 0),
		Size = UDim2.fromOffset(536, 56),
		Parent = body,
	})

	for i, form in def.forms do
		local column = ScreenUtil.card({
			Size = UDim2.fromOffset(246, 196),
			Position = UDim2.fromOffset((i - 1) * 258, 62),
			Parent = body,
		})
		ScreenUtil.heroIcon(
			{ Size = UDim2.fromOffset(78, 78), Position = UDim2.fromOffset(84, 4), Parent = column },
			heroId,
			i,
			owned and owned.skin,
			not owned
		)
		text(column, def.formNames[i], 82, 26, 20, true)
		text(column, if i == Heroes.CHAMPION then "Champion" else `Level {i}`, 106, 20)
		text(column, statText(HeroStats.form(heroId, i, owned and owned.trait)), 126, 68, 17)
	end
	text(
		body,
		`Special: {def.special.name} ({def.special.cooldown}s) - {def.special.text}`,
		260,
		46,
		19,
		true
	)

	if owned then
		renderChampion(profile, heroId, owned)
		renderTrait(profile, heroId, owned)
		renderTeamAndSkin(profile, heroId, owned)
	else
		local parent = box(344)
		text(parent, "Summon to unlock this hero.", 24, 80, 22, true)
		action(parent, "Go to Summon", Kit.colors.purple, 120, function()
			Store.set("screen", "Summon")
		end)
	end
end

function TeamScreen.start()
	view = ScreenUtil.modal("Team", "Your heroes", Kit.colors.blue)
	body = ScreenUtil.box({ Size = UDim2.fromScale(1, 1), Parent = view.content })
	view.start(function()
		local profile = Store.get("profile")
		Kit.clear(body)
		if not profile then
			Kit.label({ Text = "Loading your heroes...", Size = UDim2.fromScale(1, 1), Parent = body })
		elseif detail then
			renderDetail(profile, detail)
		else
			renderGrid(profile)
		end
	end, function()
		detail = nil
	end)
end

return TeamScreen
