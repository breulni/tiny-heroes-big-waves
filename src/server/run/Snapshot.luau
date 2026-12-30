-- Packs moving monsters into a small buffer: header 3 bytes, 6 bytes per monster, then the heroes that players
-- walk around with: 1 byte count, 7 bytes each (id, x, z, moving).
local Snapshot = {}

local MAX_MONSTERS = 140 -- keeps the packet under the 1000 byte limit of unreliable remotes
local POSITION_SCALE = 100

function Snapshot.encode(runId: number, monsters, now: number, driven): buffer
	local count = math.min(#monsters, MAX_MONSTERS)
	local heroes = driven or {}
	local data = buffer.create(3 + count * 6 + 1 + #heroes * 7)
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
		buffer.writeu8(data, offset + 5, flags)
	end
	local offset = 3 + count * 6
	buffer.writeu8(data, offset, #heroes)
	offset += 1
	for _, tower in heroes do
		buffer.writeu16(data, offset, tower.id)
		buffer.writei16(data, offset + 2, math.floor(tower.x * POSITION_SCALE + 0.5))
		buffer.writei16(data, offset + 4, math.floor(tower.z * POSITION_SCALE + 0.5))
		buffer.writeu8(data, offset + 6, if tower.steerX ~= 0 or tower.steerZ ~= 0 then 1 else 0)
		offset += 7
	end
	return data
end

return Snapshot
