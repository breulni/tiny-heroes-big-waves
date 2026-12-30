-- The always-on lobby overlay: currencies, menu buttons, the big PLAY button and the forming party.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local BattlePass = require(Shared.config.BattlePass)
local Difficulties = require(Shared.config.Difficulties)
local Heroes = require(Shared.config.Heroes)
local Maps = require(Shared.config.Maps)
local Rarities = require(Shared.config.Rarities)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Icons = require(script.Parent.Icons)

local LobbyMenu = {}

local BUTTONS = {
	{ screen = "Team", color = Kit.colors.blue },
	{ screen = "Summon", color = Kit.colors.purple },
	{ screen = "Shop", color = Kit.colors.orange },
	{ screen = "Daily", color = Kit.colors.green },
	{ screen = "Pass", color = Kit.colors.gold },
	{ screen = "Endless", color = Kit.colors.red },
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

local function attention(profile): { [string]: boolean }
	local quest = profile.quest
	return {
		Team = canUnlockChampion(profile),
		Summon = (profile.stars or 0) >= Rarities.SUMMON_COST,
		Daily = (profile.daily and profile.daily.canClaim == true)
			or (quest ~= nil and not quest.claimed and (quest.progress or 0) >= (quest.goal or math.huge)),
		Pass = canClaimPass(profile.pass),
	}
end

local function currency(parent: Instance, x: number, icon: string): TextLabel
	local pill = Kit.make("Frame", {
		Position = UDim2.fromOffset(x, 10),
		Size = UDim2.fromOffset(190, 52),
		BackgroundColor3 = Kit.colors.paper,
		Parent = parent,
	}, {
		Kit.corner(26),
		Kit.stroke(),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(232, 222, 200)),
		}),
	})
	Icons.create(icon, 42, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Parent = pill,
	})
	return Kit.label({
		Text = "",
		FontFace = Kit.fontBold,
		TextSize = 24,
		Position = UDim2.fromOffset(56, 0),
		Size = UDim2.new(1, -64, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = pill,
	})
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

local function renderParty(panel: Frame, party)
	Kit.clear(panel)
	local map = Maps.get(party.mapId)
	local difficulty = Difficulties.defs[party.difficultyId]
	local mode = if party.mode == "endless" then "Endless" else (difficulty and difficulty.name or "")
	Kit.label({
		Text = `{map and map.name or "?"} - {mode}`,
		FontFace = Kit.fontBold,
		TextSize = 28,
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.new(1, 0, 0, 36),
		Parent = panel,
	})
	for i = 1, Balance.MAX_PLAYERS_PER_RUN do
		local member = party.members[i]
		local cell = ScreenUtil.card({
			Position = UDim2.fromOffset(16 + ((i - 1) % 2) * 268, 52 + math.floor((i - 1) / 2) * 44),
			Size = UDim2.fromOffset(260, 38),
			Parent = panel,
		})
		local text = "Empty spot"
		if member then
			text = member.name .. (if member.userId == party.leader then " (leader)" else "")
		end
		Kit.label({
			Text = text,
			TextSize = 19,
			Size = UDim2.fromScale(1, 1),
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextTransparency = if member then 0 else 0.5,
			Parent = cell,
		})
	end
	local isLeader = party.leader == Players.LocalPlayer.UserId
	if isLeader then
		Kit.button({
			Text = "Start",
			Color = Kit.colors.green,
			TextSize = 30,
			Size = UDim2.fromOffset(330, 86),
			Position = UDim2.fromOffset(16, 146),
			Parent = panel,
		}, function()
			ScreenUtil.request("startParty")
		end)
	else
		Kit.label({
			Text = "Waiting for the leader to start...",
			Position = UDim2.fromOffset(16, 146),
			Size = UDim2.fromOffset(330, 86),
			Parent = panel,
		})
	end
	Kit.button({
		Text = "Leave",
		Color = Kit.colors.red,
		Size = UDim2.fromOffset(182, 86),
		Position = UDim2.fromOffset(362, 146),
		Parent = panel,
	}, function()
		ScreenUtil.request("leaveParty")
	end)
end

function LobbyMenu.start()
	local root, gui = Kit.screen("LobbyMenu", 1)

	local stars = currency(root, 12, "star")
	local tickets = currency(root, 214, "ticket")

	local dots = {}
	for i, entry in BUTTONS do
		local button = Kit.button({
			Name = entry.screen,
			Text = entry.screen,
			Color = entry.color,
			TextSize = 26,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			Size = UDim2.fromOffset(140, 86),
			Position = UDim2.fromOffset(12 + ((i - 1) % 2) * 150, 72 + math.floor((i - 1) / 2) * 94),
			Parent = root,
		}, function()
			Store.set("screen", entry.screen)
		end)
		Kit.make("UIPadding", { PaddingBottom = UDim.new(0, 10), Parent = button })
		Icons.create(string.lower(entry.screen), 42, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 7),
			Parent = button,
		})
		dots[entry.screen] = ScreenUtil.dot(button)
	end

	-- The holder breathes, so the button keeps its own scale for pressing.
	local playHolder = Kit.make("Frame", {
		Name = "PlayHolder",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(360, 116),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Parent = root,
	})
	Kit.pulse(playHolder, 1.05)
	local play = Kit.button({
		Name = "Play",
		Text = "PLAY",
		Color = Kit.colors.green,
		TextSize = 56,
		Size = UDim2.fromScale(1, 1),
		Parent = playHolder,
	}, function()
		local profile = Store.get("profile")
		if not profile then
			return
		end
		if profile.stats and profile.stats.runs == 0 then
			-- First visit: straight into the game, no menus.
			ScreenUtil.request("createParty", {
				mapId = "SunnyVillage",
				difficultyId = "Normal",
				mode = "story",
				privacy = "open",
				solo = true,
			})
		else
			Store.set("screen", "Play")
		end
	end)
	Icons.onButton(play, "play", 56).Position += UDim2.fromOffset(52, 0)

	local partyPanel = Kit.make("Frame", {
		Name = "Party",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromOffset(560, 244),
		BackgroundColor3 = Kit.colors.paper,
		Active = true,
		Visible = false,
		Parent = root,
	}, { Kit.corner(20), Kit.stroke(nil, 4) })

	Store.observe("profile", function(profile)
		stars.Text = `{profile and profile.stars or 0} stars`
		tickets.Text = `{profile and profile.luckyTickets or 0} tickets`
		local wanted = if profile then attention(profile) else {}
		for screen, dot in dots do
			dot.Visible = wanted[screen] == true
		end
	end)
	Store.observe("lobby", function(lobby)
		local party = findParty(lobby)
		partyPanel.Visible = party ~= nil
		playHolder.Visible = party == nil
		if party then
			renderParty(partyPanel, party)
		end
	end)
	Store.observe("run", function(run)
		gui.Enabled = run == nil
		if run and Store.get("screen") then
			ScreenUtil.close()
		end
	end)
end

return LobbyMenu
