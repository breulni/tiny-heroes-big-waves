-- Part helpers for monster models. All numbers are "unit" studs: a size 1 monster is about
-- 3.5 high and wide, and the kit multiplies everything by the monster's size.
-- Monsters face -Z, so negative z is the front.
local MonsterKit = {}
MonsterKit.__index = MonsterKit

local V3 = Vector3.new
local rad = math.rad

MonsterKit.WHITE = Color3.fromRGB(255, 255, 255)
MonsterKit.BLACK = Color3.fromRGB(25, 18, 35)

local function angles(rot)
	if typeof(rot) == "CFrame" then
		return rot
	end
	return rot and CFrame.Angles(rad(rot.X), rad(rot.Y), rad(rot.Z)) or CFrame.identity
end

function MonsterKit.new(name, def)
	local model = Instance.new("Model")
	model.Name = name
	local self = setmetatable(
		{ model = model, k = def.size, boss = def.boss ~= nil, top = 0, parent = model },
		MonsterKit
	)
	local root = self:raw("Part", V3(1, 1, 1), CFrame.identity, MonsterKit.BLACK)
	root.Name = "Root"
	root.Transparency = 1
	root.CastShadow = false
	model.PrimaryPart = root
	return self
end

function MonsterKit:raw(class, size, cframe, color, material)
	local p = Instance.new(class)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = self.boss
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cframe
	p.Parent = self.parent
	return p
end

function MonsterKit:add(class, size, pos, color, rot, material)
	local k = self.k
	local cf = CFrame.new(pos * k) * angles(rot)
	local p = self:raw(class, size * k, cf, color, material)
	local half = p.Size / 2
	local up = math.abs(cf.RightVector.Y) * half.X
		+ math.abs(cf.UpVector.Y) * half.Y
		+ math.abs(cf.LookVector.Y) * half.Z
	self.top = math.max(self.top, cf.Y + up)
	return p
end

-- Ellipsoid: a sphere mesh lets every axis differ, which Ball parts cannot.
function MonsterKit:blob(size, pos, color, rot, material)
	local p = self:add("Part", size, pos, color, rot, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

function MonsterKit:block(size, pos, color, rot, material)
	return self:add("Part", size, pos, color, rot, material)
end

function MonsterKit:wedge(size, pos, color, rot, material)
	return self:add("WedgePart", size, pos, color, rot, material)
end

-- Upright cylinder by default (rot is applied on top).
function MonsterKit:cylinder(height, diameter, pos, color, rot, material)
	local p = self:add("Part", V3(height, diameter, diameter), pos, color, nil, material)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(pos * self.k) * angles(rot) * CFrame.Angles(0, 0, rad(90))
	local axis = p.CFrame.RightVector.Y
	local up = math.abs(axis) * p.Size.X / 2 + math.sqrt(math.max(0, 1 - axis * axis)) * p.Size.Y / 2
	self.top = math.max(self.top, p.Position.Y + up)
	return p
end

-- z of the front surface of an ellipsoid at (x, y), so faces sit on the body instead of in it.
function MonsterKit.front(size, pos, x, y)
	local dx = (x - pos.X) / (size.X / 2)
	local dy = (y - pos.Y) / (size.Y / 2)
	return pos.Z - size.Z / 2 * math.sqrt(math.max(0, 1 - dx * dx - dy * dy))
end

-- Two big eyes with a glint-free pupil that looks slightly inward (reads as mischief).
function MonsterKit:eyes(o)
	local r = o.r
	for _, side in { -1, 1 } do
		local x = side * o.dx
		self:blob(V3(r * 2, r * 2.2, r * 1.1), V3(x, o.y, o.z), o.white or MonsterKit.WHITE, nil, o.material)
		self:blob(
			V3(r * 1.15, r * 1.3, r * 0.6),
			V3(x - side * r * 0.22, o.y - r * 0.15, o.z - r * 0.48),
			o.pupil or MonsterKit.BLACK
		)
	end
end

-- Angry eyebrows: inner ends dip.
function MonsterKit:brows(o)
	for _, side in { -1, 1 } do
		self:block(
			V3(o.width, o.height, o.height),
			V3(side * o.dx, o.y, o.z),
			o.color,
			V3(0, 0, side * (o.tilt or 22))
		)
	end
end

-- Builds into a "WingL"/"WingR" sub model that pivots at the shoulder, so the client can flap it.
function MonsterKit:wing(name, shoulder, build)
	local wing = Instance.new("Model")
	wing.Name = name
	wing.Parent = self.model
	wing.WorldPivot = CFrame.new(shoulder * self.k)
	self.parent = wing
	build(name == "WingL" and -1 or 1)
	self.parent = self.model
end

-- A pair of stubby feet; the walking tilt makes them look like steps.
function MonsterKit:feet(color, dx, z, s)
	for _, side in { -1, 1 } do
		self:blob(V3(s, s * 0.6, s * 1.35), V3(side * dx, s * 0.28, z), color)
	end
end

-- Glowing ring under a boss. Named so the client doesn't mistake it for the body.
function MonsterKit:aura(color, diameter)
	local p = self:cylinder(0.1, diameter, V3(0, 0.12, 0), color, nil, Enum.Material.Neon)
	p.Name = "Aura"
	p.Transparency = 0.45
	p.CastShadow = false
end

function MonsterKit:finish()
	self.model:SetAttribute("Height", math.floor(self.top * 10 + 0.5) / 10)
	return self.model
end

return MonsterKit
