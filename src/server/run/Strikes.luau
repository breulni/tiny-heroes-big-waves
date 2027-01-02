-- Blows on the ground that bosses announce: who stands in the shape when it lands is hit, heroes and defenders alike.
-- A shape is a function (x, z) that says whether that spot is inside.
local Strikes = {}

function Strikes.circle(x, z, radius)
	return function(px, pz)
		return (px - x) ^ 2 + (pz - z) ^ 2 <= radius * radius
	end
end

function Strikes.line(x, z, toX, toZ, width)
	local dx, dz = toX - x, toZ - z
	local length = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
	return function(px, pz)
		local along = ((px - x) * dx + (pz - z) * dz) / length
		local beside = math.abs((px - x) * dz - (pz - z) * dx) / length
		return along >= 0 and along <= length and beside <= width / 2
	end
end

function Strikes.spots(list, radius)
	return function(px, pz)
		for _, spot in list do
			if (px - spot[1]) ^ 2 + (pz - spot[2]) ^ 2 <= radius * radius then
				return true
			end
		end
		return false
	end
end

-- Defenders inside stop for `seconds`. Returns their ids.
function Strikes.stun(sim, inside, seconds)
	local ids = {}
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and inside(tower.x, tower.z) then
			tower.stunnedUntil = math.max(tower.stunnedUntil or 0, sim.time + seconds)
			table.insert(ids, id)
		end
	end
	return ids
end

-- The blow itself: stuns defenders and hurts heroes.
function Strikes.land(sim, inside, seconds, hurt)
	local ids = Strikes.stun(sim, inside, seconds)
	sim:_strike(inside, hurt)
	return ids
end

return Strikes
