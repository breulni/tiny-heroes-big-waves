-- Parties in this server: who plays together, who leads, which map. Pure bookkeeping.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)

local Parties = {}
Parties.__index = Parties

function Parties.new()
	return setmetatable({ list = {}, byUser = {}, nextId = 1 }, Parties)
end

function Parties:of(userId)
	local id = self.byUser[userId]
	return id and self.list[id]
end

function Parties:create(userId, name, choice)
	if self.byUser[userId] then
		return nil, "Leave your party first."
	end
	local party = {
		id = self.nextId,
		leader = userId,
		members = { { userId = userId, name = name } },
		mapId = choice.mapId,
		difficultyId = choice.difficultyId,
		mode = choice.mode,
		privacy = choice.privacy,
		state = "forming",
	}
	self.nextId += 1
	self.list[party.id] = party
	self.byUser[userId] = party.id
	return party
end

-- isFriend(leaderUserId, userId) may yield, so everything is checked again afterwards.
function Parties:join(userId, name, partyId, isFriend)
	local function check()
		if self.byUser[userId] then
			return nil, "Leave your party first."
		end
		local party = type(partyId) == "number" and self.list[partyId]
		if not party then
			return nil, "That party is gone."
		end
		if party.state == "ended" then
			return nil, "That run just ended."
		end
		if #party.members >= Balance.MAX_PLAYERS_PER_RUN then
			return nil, "That party is full."
		end
		return party
	end
	local party, message = check()
	if not party then
		return nil, message
	end
	while party.privacy == "friends" do
		local leader = party.leader
		if not isFriend(leader, userId) then
			return nil, "This party is for friends of the leader."
		end
		party, message = check()
		if not party then
			return nil, message
		end
		-- The lead may have changed hands while we were asking.
		if party.leader == leader then
			break
		end
	end
	table.insert(party.members, { userId = userId, name = name })
	self.byUser[userId] = party.id
	return party
end

-- Returns the party that was left; its member list is empty when it no longer exists.
function Parties:leave(userId)
	local party = self:of(userId)
	if not party then
		return nil
	end
	self.byUser[userId] = nil
	for index, member in party.members do
		if member.userId == userId then
			table.remove(party.members, index)
			break
		end
	end
	if #party.members == 0 then
		self.list[party.id] = nil
	elseif party.leader == userId then
		party.leader = party.members[1].userId
	end
	return party
end

function Parties:view()
	local list = {}
	for _, party in self.list do
		local leaderName = ""
		for _, member in party.members do
			if member.userId == party.leader then
				leaderName = member.name
			end
		end
		table.insert(list, {
			id = party.id,
			leader = party.leader,
			leaderName = leaderName,
			members = party.members,
			mapId = party.mapId,
			difficultyId = party.difficultyId,
			mode = party.mode,
			privacy = party.privacy,
			state = party.state,
			wave = party.wave,
		})
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

return Parties
