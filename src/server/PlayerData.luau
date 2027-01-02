-- The shape of a saved player and the rules that change it. Pure tables, no Roblox services.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Classes = require(Shared.config.Classes)
local Rarities = require(Shared.config.Rarities)
local Skins = require(Shared.config.Skins)
local Traits = require(Shared.config.Traits)
local BattlePass = require(Shared.config.BattlePass)
local Wardrobe = require(Shared.Wardrobe)
local Closet = require(script.Parent.Closet)
local Training = require(script.Parent.Training)
local Build = require(Shared.Build)

local PlayerData = {}

-- What a player can switch off, all on for a new one.
local SETTINGS = { shake = true, flash = true, hitstop = true }

function PlayerData.template()
	local heroes = {}
	for _, heroId in Heroes.STARTERS do
		heroes[heroId] = { copies = 0, champion = false }
	end
	-- The first hero can evolve right away, so every new player sees an evolution in the first run.
	heroes[Heroes.STARTERS[1]].champion = true
	return {
		version = 1,
		stars = Balance.STARTING_STARS,
		luckyTickets = 0,
		freeSummons = 0, -- each one is a guaranteed new hero
		rerollTokens = 0,
		pity = 0,
		summons = 0,
		heroes = heroes,
		team = table.clone(Heroes.STARTERS),
		class = Classes.FIRST, -- the hero this player is in a mission
		extraTeamSlot = false,
		wins = {},
		daily = { lastDay = 0, streak = 0 },
		quest = { day = 0, progress = 0, claimed = false },
		pass = { season = BattlePass.SEASON, xp = 0, premium = false, claimedFree = {}, claimedPremium = {} },
		skins = {},
		crystalSkin = "",
		looks = {}, -- bought looks of the player's own heroes; earned ones follow from the stats
		wear = {}, -- [classId] = { weapon = lookId, armor = lookId }
		builds = {}, -- [classId] = { xp, talents = { [talentId] = rank }, weapon, armor, amulet = itemId }
		items = {}, -- [itemId] = level, gear won in battle
		stats = { runs = 0, wins = 0, kills = 0, bosses = 0, bestEndless = 0, waves = 0, fights = 0 },
		receipts = {},
		settings = table.clone(SETTINGS),
	}
end

function PlayerData.teamSlots(data, flags)
	return if data.extraTeamSlot or (flags and flags.teamSlot)
		then Balance.MAX_TEAM_SIZE
		else Balance.TEAM_SIZE
end

-- Repairs anything an older version or a config change could leave behind.
function PlayerData.sanitize(data)
	for _, heroId in Heroes.STARTERS do
		if not data.heroes[heroId] then
			data.heroes[heroId] = { copies = 0, champion = false }
		end
	end
	local team = {}
	for _, heroId in data.team do
		if
			Heroes.get(heroId)
			and data.heroes[heroId]
			and not table.find(team, heroId)
			and #team < Balance.MAX_TEAM_SIZE
		then
			table.insert(team, heroId)
		end
	end
	if #team == 0 then
		team = table.clone(Heroes.STARTERS)
	end
	data.team = team
	if not Classes.get(data.class) then
		data.class = Classes.FIRST
	end
	Closet.sanitize(data)
	Training.sanitize(data)
	local settings, stored = {}, if type(data.settings) == "table" then data.settings else {}
	for key, default in SETTINGS do
		settings[key] = if type(stored[key]) == "boolean" then stored[key] else default
	end
	data.settings = settings
	if data.pass.season ~= BattlePass.SEASON then
		data.pass =
			{ season = BattlePass.SEASON, xp = 0, premium = false, claimedFree = {}, claimedPremium = {} }
	end
	return data
end

function PlayerData.setTeam(data, team, flags)
	if type(team) ~= "table" then
		return false, "That team is not valid."
	end
	local clean, count = {}, 0
	for _ in team do
		count += 1
	end
	if count < 1 or count > PlayerData.teamSlots(data, flags) or count ~= #team then
		return false, "That team is not valid."
	end
	for _, heroId in team do
		if not Heroes.get(heroId) or not data.heroes[heroId] or table.find(clean, heroId) then
			return false, "That team is not valid."
		end
		table.insert(clean, heroId)
	end
	data.team = clean
	return true
end

function PlayerData.setClass(data, classId)
	if not Classes.get(classId) then
		return false, "You can't pick that hero yet."
	end
	data.class = classId
	return true
end

function PlayerData.setSetting(data, key, on)
	if type(key) ~= "string" or SETTINGS[key] == nil or type(on) ~= "boolean" then
		return false, "Unknown setting."
	end
	data.settings[key] = on
	return true
end

function PlayerData.unlockChampion(data, heroId)
	local def = Heroes.get(heroId)
	local owned = def and data.heroes[heroId]
	if not owned then
		return false, "You don't have this defender yet."
	end
	if owned.champion then
		return false, "Already unlocked."
	end
	local price = Rarities.defs[def.rarity]
	if owned.copies < price.copies then
		return false, "You need more copies from summons."
	end
	if data.stars < price.stars then
		return false, "Not enough stars."
	end
	owned.copies -= price.copies
	data.stars -= price.stars
	owned.champion = true
	return true
end

function PlayerData.rerollTrait(data, heroId, rng)
	local owned = Heroes.get(heroId) and data.heroes[heroId]
	if not owned then
		return false, "You don't have this defender yet."
	end
	if data.rerollTokens > 0 then
		data.rerollTokens -= 1
	elseif data.stars >= Traits.REROLL_STARS then
		data.stars -= Traits.REROLL_STARS
	else
		return false, "Not enough stars."
	end
	owned.trait = Traits.ORDER[math.min(math.floor(rng() * #Traits.ORDER) + 1, #Traits.ORDER)]
	return true, { trait = owned.trait }
end

function PlayerData.equipSkin(data, heroId, skinId)
	local owned = Heroes.get(heroId) and data.heroes[heroId]
	if not owned then
		return false, "You don't have this defender yet."
	end
	if skinId == nil then
		owned.skin = nil
		return true
	end
	local skin = type(skinId) == "string" and Skins.defs[skinId]
	if not skin or skin.heroId ~= heroId or not Wardrobe.owns(data, skinId) then
		return false, "You don't own that skin."
	end
	owned.skin = skinId
	return true
end

function PlayerData.equipCrystal(data, skinId)
	if skinId == nil then
		data.crystalSkin = ""
		return true
	end
	local skin = type(skinId) == "string" and Skins.defs[skinId]
	if not skin or skin.kind ~= "crystal" or not Wardrobe.owns(data, skinId) then
		return false, "You don't own that skin."
	end
	data.crystalSkin = skinId
	return true
end

-- What a run needs to know about a player, copied so later changes can't leak into a running game.
function PlayerData.loadout(data)
	local heroes = {}
	for _, heroId in data.team do
		local owned = data.heroes[heroId]
		heroes[heroId] = { champion = owned.champion, trait = owned.trait, skin = owned.skin }
	end
	return {
		team = table.clone(data.team),
		heroes = heroes,
		class = data.class,
		look = Wardrobe.outfit(data, data.class),
		hero = Build.class(data, data.class),
	}
end

return PlayerData
