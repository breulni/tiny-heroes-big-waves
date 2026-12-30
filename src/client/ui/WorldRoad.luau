-- The winding road of the world map: one smooth curve through a list of points, drawn whole or in part.
-- A point is Vector2(pixels from the left, share of the height). A curve is straight maths, so mixing them is fine.
local Kit = require(script.Parent.Kit)

local WorldRoad = {}

export type Road = { points: { Vector2 }, tangents: { Vector2 }, width: number }

local BEND = 0.2

-- width = pixels of the frame it will be drawn in. A Path2D ignores UIScale for offsets, but not for shares.
function WorldRoad.new(points: { Vector2 }, width: number): Road
	local tangents = {}
	for i, point in points do
		local before, after = points[i - 1] or point, points[i + 1] or point
		tangents[i] = (after - before) * BEND
	end
	return { points = points, tangents = tangents, width = width }
end

-- The four corners of the curve between point i and i + 1.
local function corners(road: Road, i: number): (Vector2, Vector2, Vector2, Vector2)
	local a, b = road.points[i], road.points[i + 1]
	return a, a + road.tangents[i], b - road.tangents[i + 1], b
end

-- t = 1 is the first point, 2.5 is halfway between the second and the third.
function WorldRoad.at(road: Road, t: number): Vector2
	local i = math.clamp(math.floor(t), 1, #road.points - 1)
	local u = math.clamp(t - i, 0, 1)
	local a, b, c, d = corners(road, i)
	local v = 1 - u
	return a * (v * v * v) + b * (3 * v * v * u) + c * (3 * v * u * u) + d * (u * u * u)
end

local function control(width: number, point: Vector2, before: Vector2, after: Vector2): Path2DControlPoint
	return Path2DControlPoint.new(
		UDim2.fromScale(point.X / width, point.Y),
		UDim2.fromScale(before.X / width, before.Y),
		UDim2.fromScale(after.X / width, after.Y)
	)
end

-- Points path at the part from a whole point `from` up to any `to`.
function WorldRoad.shape(path: Path2D, road: Road, from: number, to: number)
	local controls = {}
	local arrive = Vector2.zero
	local i = from
	while i < to and i < #road.points do
		local u = math.min(to - i, 1)
		local a, b, c, d = corners(road, i)
		-- Cut the curve at u, so a road that is still growing keeps its bends.
		local ab, bc, cd = a:Lerp(b, u), b:Lerp(c, u), c:Lerp(d, u)
		local abc, bcd = ab:Lerp(bc, u), bc:Lerp(cd, u)
		table.insert(controls, control(road.width, a, arrive, ab - a))
		local tip = abc:Lerp(bcd, u)
		arrive = abc - tip
		if u < 1 or i + 1 >= to or i + 1 >= #road.points then
			table.insert(controls, control(road.width, tip, arrive, Vector2.zero))
		end
		i += 1
	end
	path:SetControlPoints(controls)
end

function WorldRoad.draw(props: Kit.Props, road: Road, from: number, to: number): Path2D
	local path = Kit.make("Path2D", props)
	WorldRoad.shape(path, road, from, to)
	return path
end

-- One loose line, for rivers and cracks.
function WorldRoad.line(props: Kit.Props, points: { Vector2 }, width: number): Path2D
	return WorldRoad.draw(props, WorldRoad.new(points, width), 1, #points)
end

return WorldRoad
