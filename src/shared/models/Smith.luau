-- Builds things from small parts, for looks: blades, horns, wings. Drawn from the front, in the X-Y plane.
-- Smith.new(finish) -> smith; the parts end up in smith.model.
local Smith = {}
Smith.__index = Smith

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad

function Smith.new(finish, name: string?)
	local model = Instance.new("Model")
	model.Name = name or "Smith"
	return setmetatable({ model = model, f = finish }, Smith)
end

function Smith:add(part: BasePart, cf: CFrame, size: Vector3, color: Color3, material)
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.CastShadow = false
	part.Parent = self.model
	return part
end

function Smith:box(x, y, w, h, thick, color, material, turn: number?)
	return self:add(
		Instance.new("Part"),
		CF(x, y, 0) * ANG(0, 0, rad(turn or 0)),
		V3(w, h, thick),
		color,
		material
	)
end

function Smith:ball(x, y, size, color, material)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	return self:add(part, CF(x, y, 0), V3(size, size, size), color, material)
end

function Smith:rod(x, y, long, thick, color, material, turn: number?)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	return self:add(
		part,
		CF(x, y, 0) * ANG(0, 0, rad(90 + (turn or 0))),
		V3(long, thick, thick),
		color,
		material
	)
end

-- A triangle with its right angle at (x, y): `w` wide (negative = to the left), `h` high, seen from the front.
-- `base` turns the whole triangle first.
function Smith:fin(x, y, w, h, thick, color, material, base: CFrame?)
	local side = if w > 0 then 1 else -1
	local turn = CFrame.fromMatrix(V3(x + w / 2, y + h / 2, 0), V3(0, 0, side), V3(0, 1, 0), V3(-side, 0, 0))
	return self:add(
		Instance.new("WedgePart"),
		(base or CFrame.identity) * turn,
		V3(thick, h, math.abs(w)),
		color,
		material
	)
end

-- A point: two fins back to back, `y` = where it starts.
function Smith:point(y, w, h, thick, color, material, base: CFrame?)
	self:fin(0, y, w / 2, h, thick, color, material, base)
	self:fin(0, y, -w / 2, h, thick, color, material, base)
end

-- Boxes along a list of points {x, y}, from thick to thin.
function Smith:line(points, from, to, depth, color, material)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local wide = from + (to - from) * (i - 1) / math.max(#points - 2, 1)
		self:box(
			(a[1] + b[1]) / 2,
			(a[2] + b[2]) / 2,
			wide,
			math.sqrt(dx * dx + dy * dy) + wide * 0.35,
			depth,
			color,
			material,
			math.deg(math.atan2(-dx, dy))
		)
	end
end

return Smith
