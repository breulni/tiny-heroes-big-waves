-- Loads and saves players through ProfileStore, which locks each profile to one server session.
-- Nothing else in the game touches the player data store.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local ProfileStore = require(script.Parent.lib.ProfileStore)
local PlayerData = require(script.Parent.PlayerData)
local Purchases = require(script.Parent.Purchases)
local Daily = require(script.Parent.Daily)
local DailyConfig = require(Shared.config.Daily)
local Net = require(script.Parent.Net)

local Profiles = {}

local store = ProfileStore.New("PlayerData_v1", PlayerData.template())
local sessions = {} -- [player] = { profile, flags }
local dirty = {}

function Profiles.today()
	return Daily.dayNumber(os.time())
end

-- Returns data, flags or nil when the profile is not loaded (or no longer ours).
function Profiles.get(player: Player)
	local session = sessions[player]
	if session and session.profile:IsActive() then
		return session.profile.Data, session.flags
	end
	return nil
end

function Profiles.changed(player: Player)
	dirty[player] = true
end

function Profiles.view(player: Player)
	local data, flags = Profiles.get(player)
	if not data then
		return nil
	end
	local today = Profiles.today()
	Daily.refreshQuest(data, today)
	local quest = Daily.questFor(data.quest.day)
	return {
		stars = data.stars,
		luckyTickets = data.luckyTickets,
		freeSummons = data.freeSummons,
		rerollTokens = data.rerollTokens,
		pity = data.pity,
		summons = data.summons,
		heroes = data.heroes,
		team = data.team,
		class = data.class,
		teamSlots = PlayerData.teamSlots(data, flags),
		wins = data.wins,
		daily = Daily.state(data, today),
		quest = {
			id = quest.id,
			text = quest.text,
			progress = data.quest.progress,
			goal = quest.goal,
			stars = DailyConfig.QUEST_STARS,
			claimed = data.quest.claimed,
		},
		pass = data.pass,
		skins = data.skins,
		looks = data.looks,
		wear = data.wear,
		builds = data.builds,
		items = data.items,
		crystalSkin = if data.crystalSkin ~= "" then data.crystalSkin else nil,
		stats = data.stats,
		settings = data.settings,
		flags = flags,
	}
end

-- Several changes in one frame become one push.
function Profiles.flush()
	for player in dirty do
		dirty[player] = nil
		local view = Profiles.view(player)
		if view then
			Net.push(player, "profile", view)
		end
	end
end

function Profiles.load(player: Player): boolean
	local profile = store:StartSessionAsync("User_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		if player.Parent == Players then
			player:Kick("Your save could not be loaded. Please rejoin, your progress is safe.")
		end
		return false
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	PlayerData.sanitize(profile.Data)
	profile.OnSessionEnd:Connect(function()
		sessions[player] = nil
		if player.Parent == Players then
			player:Kick("Your save was opened on another server. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return false
	end
	sessions[player] =
		{ profile = profile, flags = { doubleStars = false, teamSlot = false, randomItemsRestricted = true } }
	return true
end

function Profiles.unload(player: Player)
	local session = sessions[player]
	dirty[player] = nil
	if session then
		session.profile:EndSession()
	end
end

-- Grants a Robux receipt and waits until it is really saved. Follows the ProfileStore purchase pattern:
-- answering "granted" before the save would lose the purchase if the server crashed.
function Profiles.grantReceipt(player: Player, receiptId: string, productKey: string): boolean
	local session = sessions[player]
	if not session or not session.profile:IsActive() then
		return false
	end
	local profile = session.profile
	if Purchases.grantReceipt(profile.Data, receiptId, productKey) then
		Profiles.changed(player)
	end
	local function saved()
		local last = profile.LastSavedData
		return last and last.receipts and table.find(last.receipts, receiptId) ~= nil
	end
	while profile:IsActive() do
		if saved() then
			return true
		end
		local before = profile.LastSavedData
		profile:Save()
		if profile.LastSavedData == before then
			profile.OnAfterSave:Wait()
		end
		if saved() then
			return true
		end
		task.wait(10)
	end
	return false
end

return Profiles
