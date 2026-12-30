local Server = game:GetService("ServerScriptService").Server
local Parties = require(Server.Parties)

local function choice(privacy)
	return { mapId = "SunnyVillage", difficultyId = "Normal", mode = "story", privacy = privacy or "open" }
end
local function yes()
	return true
end
local function no()
	return false
end
-- Runs `during` while the friend check is "waiting for Roblox", then answers.
local function yielding(during, answer)
	return function()
		during()
		return answer ~= false
	end
end
local function count(parties)
	return #parties:view()
end

return function(t)
	local expect = t.expect

	t.test("creating makes the creator leader and only member", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice())
		expect.equal(party.leader, 1)
		expect.equal(#party.members, 1)
		expect.equal(party.state, "forming")
		expect.equal(parties:of(1), party)
		expect.falsy(parties:create(1, "A", choice()))
		expect.equal(count(parties), 1)
		local other = parties:create(2, "B", choice())
		expect.truthy(other.id ~= party.id)
	end)
	t.test("joining works until four players, not twice", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice())
		for id = 2, 4 do
			expect.equal(parties:join(id, "P", party.id, no), party)
		end
		expect.falsy(parties:join(5, "P", party.id, yes))
		expect.falsy(parties:join(2, "P", party.id, yes))
		expect.equal(#party.members, 4)
		expect.equal(parties:of(5), nil)
	end)
	t.test("a running party can be joined, an ended one cannot", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice())
		party.state = "running"
		expect.truthy(parties:join(2, "B", party.id, no))
		party.state = "ended"
		expect.falsy(parties:join(3, "C", party.id, no))
	end)
	t.test("joining a party that does not exist is refused", function()
		local parties = Parties.new()
		parties:create(1, "A", choice())
		for _, bad in { 99, 0, -1, 1.5, 0 / 0, "1", true, {} } do
			expect.falsy(parties:join(2, "B", bad, yes))
		end
		expect.falsy(parties:join(2, "B", nil, yes))
		expect.equal(parties:of(2), nil)
	end)
	t.test("friends only asks about the leader", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice("friends"))
		local asked
		expect.falsy(parties:join(2, "B", party.id, function(leader, user)
			asked = { leader, user }
			return false
		end))
		expect.deepEqual(asked, { 1, 2 })
		expect.equal(#party.members, 1)
		expect.truthy(parties:join(2, "B", party.id, yes))
	end)
	t.test("leaving hands the lead to the next member and removes empty parties", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice())
		parties:join(2, "B", party.id, yes)
		parties:join(3, "C", party.id, yes)
		expect.equal(parties:leave(2), party)
		expect.equal(party.leader, 1)
		parties:leave(1)
		expect.equal(party.leader, 3)
		expect.equal(parties:view()[1].leaderName, "C")
		parties:leave(3)
		expect.equal(#party.members, 0)
		expect.equal(count(parties), 0)
		expect.equal(parties:of(3), nil)
		expect.equal(parties:leave(3), nil)
		expect.equal(parties:leave(99), nil)
		expect.truthy(parties:create(3, "C", choice()))
	end)
	t.test("a party that vanishes during the friend check is not joined", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice("friends"))
		expect.falsy(parties:join(
			2,
			"B",
			party.id,
			yielding(function()
				parties:leave(1)
			end)
		))
		expect.equal(parties:of(2), nil)
		expect.equal(count(parties), 0)
	end)
	t.test("a party that fills or ends during the friend check is not joined", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice("friends"))
		for id = 2, 3 do
			parties:join(id, "P", party.id, yes)
		end
		expect.falsy(parties:join(
			9,
			"Z",
			party.id,
			yielding(function()
				parties:join(4, "D", party.id, yes)
			end)
		))
		expect.equal(#party.members, 4)
		parties:leave(4)
		expect.falsy(parties:join(
			9,
			"Z",
			party.id,
			yielding(function()
				party.state = "ended"
			end)
		))
		expect.equal(parties:of(9), nil)
	end)
	t.test("two joins of the same player during the check add them once", function()
		local parties = Parties.new()
		local first = parties:create(1, "A", choice("friends"))
		local second = parties:create(2, "B", choice())
		expect.falsy(parties:join(
			9,
			"Z",
			first.id,
			yielding(function()
				parties:join(9, "Z", second.id, yes)
			end)
		))
		expect.equal(#first.members, 1)
		expect.equal(parties:of(9), second)
	end)
	t.test("a leader handover during the check still needs friendship with the leader", function()
		local parties = Parties.new()
		local party = parties:create(1, "A", choice("friends"))
		parties:join(2, "B", party.id, yes)
		local friends = { [1] = true } -- player 9 knows A, not B
		parties:join(9, "Z", party.id, function(leader)
			if leader == 1 then
				parties:leave(1)
			end
			return friends[leader] == true
		end)
		expect.equal(party.leader, 2)
		expect.equal(parties:of(9), nil)
	end)
	t.test("the lobby view lists parties in creation order", function()
		local parties = Parties.new()
		for id = 1, 6 do
			parties:create(id, "P" .. id, choice())
		end
		local view = parties:view()
		for i = 1, 6 do
			expect.equal(view[i].id, i)
			expect.equal(view[i].leaderName, "P" .. i)
			expect.equal(view[i].mapId, "SunnyVillage")
		end
	end)
end
