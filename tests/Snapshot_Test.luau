local Server = game:GetService("ServerScriptService").Server
local Snapshot = require(Server.run.Snapshot)

-- Format: u16 runId, u8 count, then per monster u16 id, u16 dist * 100, u8 hp share, u8 flags.
local function decode(data)
	local list = {}
	for i = 1, buffer.readu8(data, 2) do
		local offset = 3 + (i - 1) * 6
		list[i] = {
			id = buffer.readu16(data, offset),
			dist = buffer.readu16(data, offset + 2) / 100,
			hp = buffer.readu8(data, offset + 4),
			flags = buffer.readu8(data, offset + 5),
		}
	end
	return buffer.readu16(data, 0), list
end
local function monster(id, extra)
	local m =
		{ id = id, dist = 0, hp = 100, maxHp = 100, slowUntil = 0, heldUntil = 0, burnUntil = 0, shield = 0 }
	for key, value in extra or {} do
		m[key] = value
	end
	return m
end

return function(t)
	local expect = t.expect

	t.test("an empty field is only a header", function()
		local data = Snapshot.encode(7, {}, 10)
		expect.equal(buffer.len(data), 3)
		local runId, list = decode(data)
		expect.equal(runId, 7)
		expect.equal(#list, 0)
	end)
	t.test("id, distance and health come back", function()
		local data = Snapshot.encode(
			3,
			{ monster(1, { dist = 12.34, hp = 50 }), monster(65535, { dist = 400.005 }) },
			0
		)
		expect.equal(buffer.len(data), 15)
		local _, list = decode(data)
		expect.equal(list[1].id, 1)
		expect.near(list[1].dist, 12.34, 0.005)
		expect.equal(list[1].hp, 128)
		expect.equal(list[2].id, 65535)
		expect.near(list[2].dist, 400, 0.011)
		expect.equal(list[2].hp, 255)
	end)
	t.test("values outside the range are clamped, a living monster never reads as dead", function()
		local _, list = decode(Snapshot.encode(1, {
			monster(1, { dist = -5, hp = 0.001 }),
			monster(2, { dist = 1e9, hp = -10 }),
			monster(3, { hp = 500 }),
		}, 0))
		expect.equal(list[1].dist, 0)
		expect.equal(list[1].hp, 1)
		expect.near(list[2].dist, 655.35)
		expect.equal(list[2].hp, 0)
		expect.equal(list[3].hp, 255)
	end)
	t.test("flags show slow, held and burn that are still running", function()
		local monsters = {}
		for bits = 0, 7 do
			table.insert(
				monsters,
				monster(bits + 1, {
					slowUntil = if bits % 2 == 1 then 11 else 10,
					heldUntil = if bits % 4 >= 2 then 11 else 9,
					burnUntil = if bits >= 4 then 11 else 0,
				})
			)
		end
		local _, list = decode(Snapshot.encode(1, monsters, 10))
		for bits = 0, 7 do
			expect.equal(list[bits + 1].flags, bits)
		end
	end)
	t.test("flags show sundered, marked and braced", function()
		local cases = {
			{ { sunderUntil = 11 }, 32 },
			{ { sunderUntil = 10 }, 0 },
			{ { markUntil = 11 }, 64 },
			{ { markUntil = 9 }, 0 },
			{ { ward = 5 }, 128 },
			{ { ward = 0, brace = 0 }, 0 },
			{ { brace = 5 }, 128 },
			{
				{
					slowUntil = 11,
					heldUntil = 11,
					burnUntil = 11,
					shield = 1,
					enraged = true,
					sunderUntil = 11,
					markUntil = 11,
					brace = 1,
				},
				255,
			},
		}
		for i, case in cases do
			local _, list = decode(Snapshot.encode(1, { monster(i, case[1]) }, 10))
			expect.equal(list[1].flags, case[2])
		end
	end)
	t.test("run ids wrap at 16 bits", function()
		expect.equal((decode(Snapshot.encode(65536 + 5, {}, 0))), 5)
	end)
	t.test("a crowd is cut off below the unreliable remote limit", function()
		local monsters = {}
		for i = 1, 400 do
			monsters[i] = monster(i)
		end
		local data = Snapshot.encode(1, monsters, 0)
		expect.truthy(buffer.len(data) <= 900)
		local _, list = decode(data)
		expect.equal(buffer.len(data), 3 + #list * 6)
		expect.equal(#list, 140)
		expect.equal(list[140].id, 140)
	end)
end
