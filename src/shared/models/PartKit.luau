-- Small part helpers for the hero models. Heroes are authored facing -Z with their feet at y = 0;
-- HeroModels scales the finished model to the height of its form, so only proportions matter here.
local PartKit = {}
PartKit.__index = PartKit

local c = Color3.fromRGB

PartKit.colors = {
	skin = c(255, 210, 170),
	eye = c(35, 25, 40),
	white = c(255, 255, 255),
	gold = c(255, 196, 40),
	steel = c(150, 165, 185),
	iron = c(70, 75, 90),
	wood = c(140, 90, 50),
}

function PartKit.shade(color, amount)
	if amount >= 0 then
		return color:Lerp(Color3.new(1, 1, 1), amount)
	end
	return color:Lerp(Color3.new(0, 0, 0), -amount)
end

function PartKit.new(model)
	return setmetatable({ model = model, muzzlePos = Vector3.new(0, 2, -1) }, PartKit)
end

local function angles(rot)
	if not rot then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
end

-- opts: rot (degrees), material, transparency, parent
function PartKit:part(className, shape, size, cframe, color, opts)
	local part = Instance.new(className)
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = opts and opts.material or Enum.Material.SmoothPlastic
	part.Transparency = opts and opts.transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Parent = opts and opts.parent or self.model
	return part
end

function PartKit:box(size, pos, color, opts)
	return self:part("Part", nil, size, CFrame.new(pos) * angles(opts and opts.rot), color, opts)
end

function PartKit:ball(diameter, pos, color, opts)
	return self:part("Part", Enum.PartType.Ball, Vector3.one * diameter, CFrame.new(pos), color, opts)
end

-- Ellipsoid: a Ball part cannot be squashed, a sphere mesh can.
function PartKit:egg(size, pos, color, opts)
	local part = self:box(size, pos, color, opts)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local function cylinder(self, diameter, length, cframe, color, opts)
	return self:part(
		"Part",
		Enum.PartType.Cylinder,
		Vector3.new(length, diameter, diameter),
		cframe,
		color,
		opts
	)
end

-- standing cylinder (axis up)
function PartKit:cyl(diameter, height, pos, color, opts)
	local cf = CFrame.new(pos) * angles(opts and opts.rot) * CFrame.Angles(0, 0, math.rad(90))
	return cylinder(self, diameter, height, cf, color, opts)
end

-- cylinder pointing forward (axis Z)
function PartKit:tube(diameter, length, pos, color, opts)
	local cf = CFrame.new(pos) * angles(opts and opts.rot) * CFrame.Angles(0, math.rad(90), 0)
	return cylinder(self, diameter, length, cf, color, opts)
end

function PartKit:rod(from, to, thickness, color, opts)
	local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
	return cylinder(self, thickness, (to - from).Magnitude, cf, color, opts)
end

-- Flat four-sided point, used for crowns, spikes, leaves tips and stars.
function PartKit:diamond(size, thickness, pos, color, opts)
	local cf = CFrame.new(pos) * angles(opts and opts.rot) * CFrame.Angles(0, 0, math.rad(45))
	return self:part("Part", nil, Vector3.new(size, size, thickness), cf, color, opts)
end

-- Sub-model that an animator rotates around `pivot` with PivotTo.
function PartKit:swing(pivot)
	local swing = Instance.new("Model")
	swing.Name = "Swing"
	swing.WorldPivot = CFrame.new(pivot)
	swing.Parent = self.model
	return swing
end

function PartKit:muzzle(pos)
	self.muzzlePos = pos
end

-- The shared tiny-hero body: big head, big eyes, mitten hands. The right hand lives in the returned Swing.
-- opts: body, boots, hands, skin, patch (colour of an eyepatch over the left eye)
function PartKit:chibi(opts)
	local colors = PartKit.colors
	for _, x in { -0.45, 0.45 } do
		self:box(Vector3.new(0.72, 0.45, 0.95), Vector3.new(x, 0.22, -0.12), opts.boots)
	end
	self:cyl(1.7, 1.35, Vector3.new(0, 1.05, 0), opts.body)
	self:ball(2.3, Vector3.new(0, 2.7, 0), opts.skin or colors.skin)
	for _, x in { -0.43, 0.43 } do
		if x < 0 and opts.patch then
			self:egg(Vector3.new(0.62, 0.66, 0.24), Vector3.new(x, 2.68, -1.08), opts.patch)
		else
			self:egg(Vector3.new(0.4, 0.56, 0.22), Vector3.new(x, 2.68, -1.08), colors.eye)
			self:egg(Vector3.new(0.16, 0.19, 0.08), Vector3.new(x - 0.07, 2.82, -1.19), colors.white)
		end
	end
	self:egg(Vector3.new(0.44, 0.17, 0.14), Vector3.new(0, 2.27, -1.07), Color3.fromRGB(130, 60, 60))
	for _, x in { -0.74, 0.74 } do
		self:egg(
			Vector3.new(0.36, 0.22, 0.14),
			Vector3.new(x, 2.34, -0.82),
			Color3.fromRGB(255, 140, 135),
			{ rot = Vector3.new(0, -x * 55, 0) }
		)
	end
	self:ball(0.62, Vector3.new(-1.05, 1.15, -0.2), opts.hands or opts.skin or colors.skin)
	local swing = self:swing(Vector3.new(0.8, 1.6, 0))
	self:ball(
		0.62,
		Vector3.new(1.08, 1.15, -0.35),
		opts.hands or opts.skin or colors.skin,
		{ parent = swing }
	)
	return swing
end

-- Heroic body: broad armoured shoulders, a smaller head and a determined look. Replaces the toy-like chibi body.
-- opts: body, trim, boots, hands, skin, material. The right arm lives in the returned Swing.
function PartKit:warrior(opts)
	local colors = PartKit.colors
	local v = Vector3.new
	local cloth = { material = opts.material or Enum.Material.Metal }
	local metal = { material = Enum.Material.Metal }
	local skin = opts.skin or colors.skin
	local legs = PartKit.shade(opts.boots, 0.12)
	for _, s in { -1, 1 } do
		self:box(v(0.76, 0.5, 1.1), v(0.44 * s, 0.25, -0.14), opts.boots)
		self:box(v(0.6, 1.1, 0.68), v(0.42 * s, 0.98, 0), legs)
		self:box(v(0.66, 0.42, 0.24), v(0.43 * s, 0.95, -0.38), opts.trim, metal)
	end
	self:box(v(1.35, 0.7, 0.88), v(0, 1.78, 0), PartKit.shade(opts.body, -0.25), cloth)
	self:box(v(1.95, 1.02, 1.14), v(0, 2.52, -0.02), opts.body, cloth)
	self:cyl(0.62, 0.4, v(0, 3.1, 0), skin)
	self:egg(v(1.3, 1.42, 1.3), v(0, 3.74, -0.04), skin)
	for _, s in { -1, 1 } do
		self:box(v(0.3, 0.13, 0.08), v(0.27 * s, 3.72, -0.67), colors.eye)
		self:box(
			v(0.44, 0.12, 0.14),
			v(0.28 * s, 3.88, -0.65),
			opts.brow or colors.eye,
			{ rot = v(0, 0, 16 * s) }
		)
	end
	local swing = self:swing(v(1.2, 2.75, 0))
	for _, s in { -1, 1 } do
		local arm = if s == 1 then swing else self.model
		self:rod(v(1.2 * s, 2.7, 0), v(1.38 * s, 1.95, -0.12), 0.5, opts.body, { parent = arm })
		self:rod(
			v(1.38 * s, 2, -0.1),
			v(1.3 * s, 1.5, -0.55),
			0.62,
			opts.trim,
			{ parent = arm, material = metal.material }
		)
		self:ball(0.56, v(1.28 * s, 1.42, -0.62), opts.hands or skin, { parent = arm })
		self:egg(
			v(1.05, 0.78, 1.15),
			v(1.22 * s, 2.95, 0),
			opts.trim,
			{ parent = arm, material = metal.material, rot = v(0, 0, -18 * s) }
		)
	end
	return swing
end

-- Champion pieces. Together they cost 1 (aura), 5 (crown) and 2 (cape) parts.
function PartKit:aura(color, diameter)
	self:cyl(
		diameter or 3.6,
		0.12,
		Vector3.new(0, 0.06, 0),
		color,
		{ material = Enum.Material.Neon, transparency = 0.45 }
	)
end

-- Bronze or silver base under an upgraded hero, so the level reads from the overview camera.
function PartKit:base(form)
	if form == 2 then
		self:cyl(3.1, 0.16, Vector3.new(0, 0.08, 0), Color3.fromRGB(205, 130, 70))
	elseif form == 3 then
		self:cyl(3.5, 0.16, Vector3.new(0, 0.08, 0), Color3.fromRGB(215, 230, 245))
		self:cyl(2.8, 0.14, Vector3.new(0, 0.17, 0), Color3.fromRGB(70, 140, 230))
	elseif form == 4 then
		self:cyl(4.3, 0.08, Vector3.new(0, 0.04, 0), PartKit.colors.gold)
	end
end

-- Champion stars. The client turns this sub model around the hero.
function PartKit:orbit(color)
	local orbit = Instance.new("Model")
	orbit.Name = "Orbit"
	orbit.WorldPivot = CFrame.new(0, 2.3, 0)
	orbit.Parent = self.model
	for i = 1, 3 do
		local turn = CFrame.Angles(0, i * math.pi * 2 / 3, 0)
		self:diamond(
			0.42,
			0.22,
			turn:VectorToWorldSpace(Vector3.new(0, 0, 2.05)) + Vector3.new(0, 2 + i * 0.3, 0),
			color,
			{ material = Enum.Material.Neon, parent = orbit, rot = Vector3.new(0, i * 120, 0) }
		)
	end
end

function PartKit:crown(center, diameter, gem)
	local gold = PartKit.colors.gold
	local r = diameter / 2
	self:cyl(diameter, 0.34, center, gold)
	self:diamond(diameter * 0.34, 0.18, center + Vector3.new(0, 0.34, -r + 0.12), gold)
	self:diamond(
		diameter * 0.3,
		0.18,
		center + Vector3.new(-r + 0.14, 0.3, 0.1),
		gold,
		{ rot = Vector3.new(0, 70, 0) }
	)
	self:diamond(
		diameter * 0.3,
		0.18,
		center + Vector3.new(r - 0.14, 0.3, 0.1),
		gold,
		{ rot = Vector3.new(0, -70, 0) }
	)
	self:ball(0.34, center + Vector3.new(0, 0.05, -r - 0.02), gem, { material = Enum.Material.Neon })
end

function PartKit:cape(color, trim)
	self:box(Vector3.new(2.3, 2.1, 0.18), Vector3.new(0, 1.25, 1.05), color, { rot = Vector3.new(-16, 0, 0) })
	self:box(Vector3.new(2.4, 0.3, 0.24), Vector3.new(0, 0.3, 1.34), trim, { rot = Vector3.new(-16, 0, 0) })
end

return PartKit
