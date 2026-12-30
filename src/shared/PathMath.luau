-- Distance-along-path math shared by the server simulation and the client's monster rendering.
local PathMath = {}

-- points: {{x, z}, ...} -> compiled path
function PathMath.compile(points)
	local segments, total = {}, 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local length = math.sqrt(dx * dx + dz * dz)
		table.insert(
			segments,
			{ x = a[1], z = a[2], dx = dx / length, dz = dz / length, length = length, start = total }
		)
		total += length
	end
	return { segments = segments, length = total }
end

-- Returns x, z, dirX, dirZ
function PathMath.at(path, distance)
	local segments = path.segments
	distance = math.clamp(distance, 0, path.length)
	for i = 1, #segments do
		local s = segments[i]
		if distance <= s.start + s.length or i == #segments then
			local along = distance - s.start
			return s.x + s.dx * along, s.z + s.dz * along, s.dx, s.dz
		end
	end
	error("empty path")
end

return PathMath
