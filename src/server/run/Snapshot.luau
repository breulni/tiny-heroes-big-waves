-- Packs moving monsters into a small buffer: header 3 bytes, 6 bytes per monster.
local Snapshot = {}

local MAX_MONSTERS = 140 -- keeps the packet under the 1000 byte limit of unreliable remotes

function Snapshot.encode(runId: number, monsters, now: number): buffer
	local count = math.min(#monsters, MAX_MONSTERS)
	local data = buffer.create(3 + count * 6)
	buffer.writeu16(data, 0, runId % 65536)
	buffer.writeu8(data, 2, count)
	for i = 1, count do
		local monster = monsters[i]
		local offset = 3 + (i - 1) * 6
		buffer.writeu16(data, offset, monster.id)
		buffer.writeu16(data, offset + 2, math.clamp(math.floor(monster.dist * 100 + 0.5), 0, 65535))
		buffer.writeu8(data, offset + 4, math.clamp(math.ceil(monster.hp / monster.maxHp * 255), 0, 255))
		local flags = 0
		if now < monster.slowUntil then
			flags += 1
		end
		if now < monster.heldUntil then
			flags += 2
		end
		if now < monster.burnUntil then
			flags += 4
		end
		if monster.shield > 0 then
			flags += 8
		end
		if monster.enraged then
			flags += 16
		end
		if now < (monster.sunderUntil or 0) then
			flags += 32
		end
		if now < (monster.markUntil or 0) then
			flags += 64
		end
		if (monster.ward or 0) > 0 or (monster.brace or 0) > 0 then
			flags += 128
		end
		buffer.writeu8(data, offset + 5, flags)
	end
	return data
end

return Snapshot
