-- Pure placement rules for decoration: keep path, slots and reserved spots free and visible.
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)

local Layout = {}
Layout.__index = Layout

-- The default play camera, relative to the arena centre.
Layout.CAMERA = { x = 0, y = 95, z = 75 }
Layout.SLOT_CLEARANCE = 5

function Layout.new(map)
	return setmetatable({ map = map, taken = {} }, Layout)
end

local function segmentDistance(x, z, a, b)
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local length = dx * dx + dz * dz
	local t = if length > 0 then math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / length, 0, 1) else 0
	return math.sqrt((x - a[1] - t * dx) ^ 2 + (z - a[2] - t * dz) ^ 2)
end

function Layout:pathDistance(x, z)
	local best = math.huge
	for _, path in self.map.paths do
		for i = 1, #path - 1 do
			best = math.min(best, segmentDistance(x, z, path[i], path[i + 1]))
		end
	end
	return best
end

function Layout:slotDistance(x, z)
	local best = math.huge
	for _, slot in self.map.slots do
		best = math.min(best, math.sqrt((x - slot[1]) ^ 2 + (z - slot[2]) ^ 2))
	end
	return best
end

-- Ground point that the top of something at (x, height, z) covers, seen from the play camera.
function Layout.shadowTip(x, z, height)
	local camera = Layout.CAMERA
	local k = camera.y / (camera.y - math.min(height, camera.y - 20))
	return camera.x + (x - camera.x) * k, camera.z + (z - camera.z) * k
end

function Layout:reserve(x, z, radius)
	table.insert(self.taken, { x, z, radius })
end

function Layout:isFree(x, z, radius, height)
	local halfPath = Maps.PATH_WIDTH / 2
	if self:pathDistance(x, z) < halfPath + radius + 0.5 then
		return false
	end
	if self:slotDistance(x, z) < Layout.SLOT_CLEARANCE + radius then
		return false
	end
	for _, spot in self.taken do
		if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (radius + spot[3]) ^ 2 then
			return false
		end
	end
	if height and height > 1 then
		local tipX, tipZ = Layout.shadowTip(x, z, height)
		local length = math.sqrt((tipX - x) ^ 2 + (tipZ - z) ^ 2)
		local steps = math.ceil(length / 1.5)
		for i = 1, steps do
			local px, pz = x + (tipX - x) * i / steps, z + (tipZ - z) * i / steps
			-- the covered strip narrows towards the tip, so half the radius is enough here
			if self:pathDistance(px, pz) < halfPath - 1 + radius * 0.6 then
				return false
			end
			if self:slotDistance(px, pz) < 3 + radius * 0.6 then
				return false
			end
		end
	end
	return true
end

return Layout
