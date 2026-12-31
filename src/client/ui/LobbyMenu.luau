-- The always-on lobby overlay: one big PLAY button, everything else small, and the forming party.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local BattlePass = require(Shared.config.BattlePass)
local Difficulties = require(Shared.config.Difficulties)
local Heroes = require(Shared.config.Heroes)
local Maps = require(Shared.config.Maps)
local Progress = require(Shared.Progress)
local Rarities = require(Shared.config.Rarities)
local Store = require(script.Parent.Parent.Store)
local HeroPick = require(script.Parent.HeroPick)
local HeroScreen = require(script.Parent.HeroScreen)
local Icons = require(script.Parent.Icons)
local Invite = require(script.Parent.Invite)
local Kit = require(script.Parent.Kit)
local MapArt = require(script.Parent.MapArt)
local ModelView = require(script.Parent.ModelView)
local NewLooks = require(script.Parent.NewLooks)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local LobbyMenu = {}

local WARM_AFTER = 4 -- the lobby itself loads first

-- `later` buttons only appear once the first run is finished, so a new player sees one clear choice.
local BUTTONS = {
	{ screen = "Team", text = "Defenders" },
	{ screen = "Summon", text = "Summon" },
	{ screen = "Daily", text = "Daily" },
	{ screen = "Hero", text = "Your hero", icon = "become", later = true },
	{ screen = "Wardrobe", text = "Looks", icon = "shield", later = true },
	{ screen = "Shop", text = "Shop", later = true },
	{ screen = "Pass", text = "Pass", later = true },
	{ screen = "Endless", text = "Endless", later = true },
}

local function canUnlockChampion(profile): boolean
	for heroId, owned in profile.heroes or {} do
		local def = Heroes.get(heroId)
		local rarity = def and Rarities.defs[def.rarity]
		if
			rarity
			and not owned.champion
			and (owned.copies or 0) >= rarity.copies
			and (profile.stars or 0) >= rarity.stars
		then
			return true
		end
	end
	return false
end

local function canClaimPass(pass): boolean
	if not pass then
		return false
	end
	for tier in BattlePass.tiers do
		if (pass.xp or 0) >= tier * BattlePass.XP_PER_TIER then
			local key = tostring(tier)
			if not (pass.claimedFree or {})[key] then
				return true
			end
			if pass.premium and not (pass.claimedPremium or {})[key] then
				return true
			end
		end
	end
	return false
end

-- A dot only where something is really waiting to be taken.
local function attention(profile): { [string]: boolean }
	local quest = profile.quest
	return {
		Team = canUnlockChampion(profile) or NewLooks.any(false),
		Summon = (profile.stars or 0) >= Rarities.SUMMON_COST or (profile.freeSummons or 0) > 0,
		Daily = (profile.daily and profile.daily.canClaim == true)
			or (quest ~= nil and not quest.claimed and (quest.progress or 0) >= (quest.goal or math.huge)),
		Pass = canClaimPass(profile.pass),
		Wardrobe = NewLooks.any(true),
		Hero = HeroScreen.waiting(profile),
	}
end

local function runsOf(profile): number
	return profile and profile.stats and profile.stats.runs or 0
end

-- The next battle that is not won yet, for the line above PLAY.
local function nextBattle(profile): string
	local wins = profile and profile.wins or {}
	for _, difficultyId in Difficulties.ORDER do
		for _, mapId in Maps.ORDER do
			local won = wins[mapId] and wins[mapId][difficultyId]
			if not won and Progress.isUnlocked(wins, mapId, difficultyId) then
				local name = Maps.defs[mapId].name
				return if difficultyId == Difficulties.ORDER[1]
					then name
					else `{name}, {Difficulties.defs[difficultyId].name}`
			end
		end
	end
	return "Endless"
end

local function findParty(lobby)
	if not lobby or not lobby.myParty then
		return nil
	end
	for _, party in lobby.parties or {} do
		if party.id == lobby.myParty and party.state == "forming" then
			return party
		end
	end
	return nil
end

local function memberCell(panel: Frame, index: number, member, leader: number)
	local cell = ScreenUtil.card({
		Position = UDim2.fromOffset(18 + (index - 1) * 152, 62),
		Size = UDim2.fromOffset(142, 124),
		Parent = panel,
	}, if member then Kit.colors.crystal else nil)
	if not member then
		Kit.label({
			Text = "Open spot",
			TextSize = 21,
			TextColor3 = Kit.colors.muted,
			Size = UDim2.fromScale(1, 1),
			Parent = cell,
		})
		return
	end
	Kit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = `rbxthumb://type=AvatarHeadShot&id={math.max(member.userId, 1)}&w=150&h=150`,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(80, 80),
		Parent = cell,
	})
	Kit.label({
		Text = member.name,
		FontFace = Kit.fontBold,
		TextSize = 21,
		TextColor3 = if member.userId == leader then Kit.colors.gold else Kit.colors.text,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.new(0, 6, 1, -34),
		Size = UDim2.new(1, -12, 0, 30),
		Parent = cell,
	})
end

local function renderParty(panel: Frame, party)
	Kit.clear(panel)
	local map = Maps.get(party.mapId)
	local difficulty = Difficulties.defs[party.difficultyId]
	local mode = if party.mode == "endless" then "Endless" else (difficulty and difficulty.name or "")
	Kit.title({
		Text = `{map and map.name or "?"}, {mode}`,
		TextSize = 32,
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -36, 0, 44),
		Parent = panel,
	})
	for i = 1, Balance.MAX_PLAYERS_PER_RUN do
		memberCell(panel, i, party.members[i], party.leader)
	end
	if party.leader == Players.LocalPlayer.UserId then
		Kit.button({
			Text = "MARCH",
			Color = Kit.colors.orange,
			TextSize = 38,
			Size = UDim2.fromOffset(294, 88),
			Position = UDim2.fromOffset(18, 200),
			Parent = panel,
		}, function()
			ScreenUtil.request("startParty")
		end)
	else
		Kit.label({
			Text = "Waiting for the leader to march...",
			TextSize = 23,
			TextColor3 = Kit.colors.muted,
			Position = UDim2.fromOffset(18, 200),
			Size = UDim2.fromOffset(294, 88),
			Parent = panel,
		})
	end
	Kit.button({
		Text = "INVITE",
		Color = Kit.colors.blue,
		TextSize = 26,
		Size = UDim2.fromOffset(146, 88),
		Position = UDim2.fromOffset(322, 200),
		Parent = panel,
	}, Invite.open)
	Kit.button({
		Text = "LEAVE",
		Color = Kit.colors.paperDark,
		TextSize = 26,
		Size = UDim2.fromOffset(140, 88),
		Position = UDim2.fromOffset(478, 200),
		Parent = panel,
	}, function()
		ScreenUtil.request("leaveParty")
	end)
end

local function menuButton(root: Instance, entry): (TextButton, Frame)
	local button = Kit.button({
		Name = entry.screen,
		Text = entry.text,
		Color = Kit.colors.paperDark,
		TextColor3 = Kit.colors.text,
		TextSize = 24,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Size = UDim2.fromOffset(140, 86),
		Visible = false,
		Parent = root,
	}, function()
		ScreenUtil.go(entry.screen)
	end)
	Kit.make("UIPadding", { PaddingBottom = UDim.new(0, 9), Parent = button })
	Icons.create(entry.icon or string.lower(entry.screen), 38, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Parent = button,
	}, Kit.colors.gold)
	return button, ScreenUtil.dot(button)
end

local function play()
	local profile = Store.get("profile")
	if not profile then
		return
	end
	if runsOf(profile) == 0 then
		-- First visit: pick a hero and go, no other menus.
		HeroPick.open(function()
			if
				ScreenUtil.request("createParty", {
					mapId = Maps.ORDER[1],
					difficultyId = Difficulties.ORDER[1],
					mode = "story",
					privacy = "open",
					solo = true,
				})
			then
				ScreenUtil.close()
			end
		end)
	else
		ScreenUtil.go("Play")
	end
end

function LobbyMenu.start()
	local root, gui = Kit.screen("LobbyMenu", 1)
	local purse = ScreenUtil.purse(root, UDim2.fromOffset(18, 12), true)
	purse.AnchorPoint = Vector2.zero
	purse.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	Scene.gradient({
		Name = "PurseBack",
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.fromOffset(420, 56),
		Parent = root,
	}, { Kit.colors.ink }, { 0.15, 0.4, 1 }, 0)

	local buttons, dots = {}, {}
	for _, entry in BUTTONS do
		buttons[entry.screen], dots[entry.screen] = menuButton(root, entry)
	end

	-- Low light under the call to action, so it stands out against any part of the lobby.
	local dock = ScreenUtil.box({
		Name = "Dock",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(400, 190),
		Parent = root,
	})
	local glow = Scene.image("glow", {
		Position = UDim2.new(0.5, 0, 1, -62),
		Size = UDim2.fromOffset(980, 420),
		ImageColor3 = Kit.colors.orange,
		ImageTransparency = 0.5,
		ZIndex = 0,
		Parent = dock,
	})
	Scene.loop(glow, 1.4, { ImageTransparency = 0.72 }, true)
	local goal = Kit.title({
		Text = "",
		TextSize = 27,
		TextWrapped = false,
		Position = UDim2.fromOffset(-100, 8),
		Size = UDim2.new(1, 200, 0, 36),
		Parent = dock,
	})
	-- The holder breathes, so the button keeps its own scale for pressing.
	local playHolder = ScreenUtil.box({
		Name = "PlayHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -66),
		Size = UDim2.fromOffset(400, 132),
		Parent = dock,
	})
	Kit.pulse(playHolder, 1.035)
	ScreenUtil.fireButton({
		Name = "Play",
		Text = "PLAY",
		TextSize = 84,
		Size = UDim2.fromScale(1, 1),
		Parent = playHolder,
	}, play)

	local invite = Kit.button({
		Name = "Invite",
		Text = "INVITE\nFRIENDS",
		Color = Kit.colors.paperDark,
		TextSize = 23,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.5, 222, 1, -18),
		Size = UDim2.fromOffset(150, 86),
		Visible = false,
		Parent = root,
	}, Invite.open)
	local canInvite = false

	local partyPanel = Kit.make("Frame", {
		Name = "Party",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(636, 304),
		BackgroundColor3 = Kit.colors.paper,
		BackgroundTransparency = 0.05,
		Active = true,
		Visible = false,
		Parent = root,
	}, { Kit.corner(8), Kit.stroke(Kit.colors.edge, 3) })

	local function update()
		local profile, party = Store.get("profile"), findParty(Store.get("lobby"))
		dock.Visible = party == nil
		partyPanel.Visible = party ~= nil
		invite.Visible = canInvite and party == nil
		if party then
			renderParty(partyPanel, party)
		end
		local wanted = if profile then attention(profile) else {}
		local index = 0
		for _, entry in BUTTONS do
			local button = buttons[entry.screen]
			button.Visible = profile ~= nil and (not entry.later or runsOf(profile) > 0)
			dots[entry.screen].Visible = wanted[entry.screen] == true
			if button.Visible then
				button.Position = UDim2.fromOffset(12 + (index % 2) * 150, 72 + index // 2 * 94)
				index += 1
			end
		end
		goal.Text = if not profile then "" else `Next battle: {nextBattle(profile)}`
		glow.ImageColor3 =
			Kit.colors.orange:Lerp(MapArt.COLORS[Progress.furthestMap(profile and profile.wins)], 0.4)
	end
	Store.observe("profile", update)
	Store.observe("lobby", update)
	Store.observe("newLooks", update)
	Store.observe("run", function(run)
		gui.Enabled = run == nil
		if run and Store.get("screen") then
			ScreenUtil.close()
		end
	end)
	task.delay(WARM_AFTER, function()
		local keys = {}
		for _, heroId in Heroes.ORDER do
			table.insert(keys, `hero/{heroId}/1`)
		end
		for _, mapId in Maps.ORDER do
			table.insert(keys, `monster/{Maps.defs[mapId].monsters.final}`)
		end
		for _, key in MapArt.props() do
			table.insert(keys, key)
		end
		ModelView.warm(keys)
	end)
	task.spawn(function()
		canInvite = Invite.allowed()
		update()
	end)
end

return LobbyMenu
