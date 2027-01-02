-- Scenery helpers: generated meshes, and shapes built from parts. Every prop stands on the ground at (x, z) and is turned by yaw degrees.
local Models = require(game:GetService("ReplicatedStorage").Shared.Models)

local Props = {}

Props.SCORCH = "rbxasset://textures/particles/explosion01_core_main.dds" -- soft dark blotch

local rgb = Color3.fromRGB
local rad = math.rad

function Props.part(parent, size, cf, color, material, shape)
	local part = Instance.new("Part")
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	-- tiny parts cost shadow time and add nothing to the look
	part.CastShadow = size.X * size.Y * size.Z > 12
	part.Parent = parent
	return part
end

local part = Props.part

function Props.block(parent, base, x, y, z, sx, sy, sz, color, material)
	return part(parent, Vector3.new(sx, sy, sz), base * CFrame.new(x, y, z), color, material)
end

-- upright cylinder, centre at (x, y, z)
function Props.drum(parent, base, x, y, z, diameter, height, color, material)
	return part(
		parent,
		Vector3.new(height, diameter, diameter),
		base * CFrame.new(x, y, z) * CFrame.Angles(0, 0, rad(90)),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

function Props.ball(parent, base, x, y, z, diameter, color, material)
	return part(
		parent,
		Vector3.new(diameter, diameter, diameter),
		base * CFrame.new(x, y, z),
		color,
		material,
		Enum.PartType.Ball
	)
end

-- two wedges meeting in a ridge that runs along local X
function Props.roof(parent, base, y, width, height, depth, color, material)
	for _, side in { -1, 1 } do
		local wedge = Instance.new("WedgePart")
		wedge.Size = Vector3.new(width, height, depth / 2)
		wedge.CFrame = base
			* CFrame.new(0, y + height / 2, side * depth / 4)
			* CFrame.Angles(0, if side > 0 then rad(180) else 0, 0)
		wedge.Color = color
		wedge.Material = material or Enum.Material.SmoothPlastic
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanTouch = false
		wedge.CanQuery = false
		wedge.Parent = parent
	end
end

-- A generated prop. Returns nil when the mesh library does not have it, so an arena always builds.
function Props.mesh(parent, key, cf, scale, shadow)
	if not Models.has("prop/" .. key) then
		return nil
	end
	return Models.place(parent, key, cf, scale, shadow)
end

-- A list of props: { key, x, z, yaw, scale, y, shadow }.
function Props.meshes(parent, list)
	for _, p in list do
		Props.mesh(parent, p[1], Props.at(p[2], p[3], p[4], p[6]), p[5], p[7])
	end
end

-- something the avatar can stand on
function Props.solid(part)
	part.CanCollide = true
	part.CanQuery = true
	part.CastShadow = false
	return part
end

local block, drum, ball, roof = Props.block, Props.drum, Props.ball, Props.roof

function Props.wedge(parent, size, cf, color, material, className)
	local wedge = Instance.new(className or "WedgePart")
	wedge.Size = size
	wedge.CFrame = cf
	wedge.Color = color
	wedge.Material = material or Enum.Material.SmoothPlastic
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanTouch = false
	wedge.CanQuery = false
	wedge.CastShadow = size.X * size.Y * size.Z > 60
	wedge.Parent = parent
	return wedge
end

-- A group the client animates (see client/world/Ambience). Atomic, so all its parts stream in together.
function Props.motion(parent, kind, speed, amplitude, axis)
	local model = Instance.new("Model")
	model.Name = "Motion"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Motion", kind)
	model:SetAttribute("Speed", speed)
	model:SetAttribute("Amplitude", amplitude or 0)
	model:SetAttribute("Axis", axis or Vector3.yAxis)
	model:AddTag("AmbientMotion")
	model.Parent = parent
	return model
end

function Props.glow(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
end

function Props.emitter(parent, properties)
	local emitter = Instance.new("ParticleEmitter")
	for key, value in properties do
		emitter[key] = value
	end
	emitter.Parent = parent
	return emitter
end

function Props.smoke(source, color, size, rate)
	Props.emitter(source, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(color),
		Size = NumberSequence.new(size, size * 2.6),
		Transparency = NumberSequence.new(0.45, 1),
		Lifetime = NumberRange.new(3, 4.5),
		Rate = rate,
		Speed = NumberRange.new(2, 3.5),
		SpreadAngle = Vector2.new(12, 12),
	})
end

-- An invisible sheet high above the arena that lets flakes or embers drift through the view.
function Props.weather(parent, height, direction, properties)
	local sheet = Props.part(parent, Vector3.new(170, 1, 110), CFrame.new(0, height, 0), Color3.new(1, 1, 1))
	sheet.Name = "Weather"
	sheet.Transparency = 1
	sheet.CastShadow = false
	local emitter = Props.emitter(sheet, properties)
	emitter.EmissionDirection = direction
end

-- A ring of glowing haze far around an arena that fades up into the night sky. Weak phones do not draw the
-- Atmosphere, so without this they see the bare default sky behind the scenery.
function Props.skyline(parent, low, high, top, radius, bottom)
	local SIDES, RADIUS, BOTTOM = 10, radius or 400, bottom or -60
	local host = Props.part(parent, Vector3.one, CFrame.new(), low)
	host.Name = "Skyline"
	host.Transparency = 1
	host.CastShadow = false
	for i = 1, SIDES do
		local out = CFrame.Angles(0, rad(360 / SIDES * i), 0)
		local at = out.LookVector * RADIUS
		local function anchor(y)
			local attachment = Instance.new("Attachment")
			-- a beam leaves along X and is as wide as Y
			attachment.CFrame = CFrame.fromMatrix(at + Vector3.new(0, y, 0), Vector3.yAxis, out.RightVector)
			attachment.Parent = host
			return attachment
		end
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = anchor(BOTTOM), anchor(top)
		local width = 2 * RADIUS * math.tan(math.pi / SIDES) + 0.1
		beam.Width0, beam.Width1 = width, width
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Segments = 12
		beam.FaceCamera = false
		beam.LightInfluence = 0
		beam.LightEmission = 0
		beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, low),
			ColorSequenceKeypoint.new(0.25, low),
			ColorSequenceKeypoint.new(0.6, high),
			ColorSequenceKeypoint.new(1, high),
		})
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = host
	end
end

function Props.at(x, z, yaw, y)
	return CFrame.new(x, y or 0, z) * CFrame.Angles(0, rad(yaw or 0), 0)
end

function Props.cottage(parent, cf, wall, roofColor, smoking)
	block(parent, cf, 0, 2.8, 0, 9, 5.6, 7, wall)
	roof(parent, cf, 5.6, 10.4, 3.8, 8.8, roofColor)
	block(parent, cf, 0, 1.7, 3.55, 2.2, 3.4, 0.3, rgb(120, 76, 48), Enum.Material.WoodPlanks)
	for _, x in { -2.9, 2.9 } do
		block(parent, cf, x, 3.2, 3.55, 1.9, 1.9, 0.3, rgb(255, 224, 140), Enum.Material.Neon).Transparency =
			0.15
		if x < 0 then
			block(parent, cf, x, 1.95, 3.75, 2.3, 0.45, 0.6, rgb(225, 80, 90))
		end
	end
	local chimney = block(parent, cf, 2.8, 8.4, -1.4, 1.3, 3, 1.3, rgb(150, 90, 80), Enum.Material.Brick)
	if smoking then
		Props.smoke(chimney, rgb(240, 240, 250), 1.2, 0.8)
	end
	block(parent, cf, 0, 9.45, 0, 10.8, 0.4, 0.6, roofColor:Lerp(rgb(0, 0, 0), 0.25)).CastShadow = false
	block(parent, cf, 0, 0.2, 4.2, 3.2, 0.4, 1.2, rgb(190, 184, 176), Enum.Material.Slate)
end

function Props.tree(parent, cf, leaf, size)
	local s = size or 1
	drum(parent, cf, 0, 1.6 * s, 0, 1.3 * s, 3.2 * s, rgb(128, 86, 52), Enum.Material.Wood)
	ball(parent, cf, 0, 4.4 * s, 0, 4.6 * s, leaf)
	ball(parent, cf, 1.1 * s, 5.8 * s, 0.4 * s, 2.8 * s, leaf:Lerp(rgb(255, 255, 190), 0.18))
end

function Props.pine(parent, cf, leaf, snow, size)
	local s = size or 1
	drum(parent, cf, 0, 0.9 * s, 0, 1.1 * s, 1.8 * s, rgb(110, 76, 56), Enum.Material.Wood)
	drum(parent, cf, 0, 2.4 * s, 0, 4.8 * s, 1.4 * s, leaf)
	drum(parent, cf, 0, 3.8 * s, 0, 3.5 * s, 1.4 * s, leaf)
	drum(parent, cf, 0, 5.2 * s, 0, 2.2 * s, 1.4 * s, leaf)
	ball(parent, cf, 0, 6.2 * s, 0, 1.6 * s, snow)
end

-- runs along local X
function Props.fence(parent, cf, length, color)
	local posts = math.max(2, math.floor(length / 7) + 1)
	for i = 0, posts - 1 do
		block(parent, cf, -length / 2 + i * length / (posts - 1), 1.1, 0, 0.6, 2.2, 0.6, color)
	end
	block(parent, cf, 0, 1.55, 0, length, 0.35, 0.25, color)
	block(parent, cf, 0, 0.8, 0, length, 0.35, 0.25, color)
end

function Props.flower(parent, cf, petals)
	ball(parent, cf, 0, 0.35, 0, 0.9, petals)
	ball(parent, cf, 0.75, 0.2, 0.5, 0.6, rgb(255, 240, 150))
end

function Props.bush(parent, cf, leaf, size)
	ball(parent, cf, 0, 0.6, 0, 2.4 * size, leaf)
	ball(parent, cf, 1.2 * size, 0.4, 0.3, 1.7 * size, leaf:Lerp(rgb(255, 255, 180), 0.15))
end

function Props.rock(parent, cf, color, size, material)
	part(
		parent,
		Vector3.new(2.4, 1.6, 2) * size,
		cf * CFrame.new(0, 0.5 * size, 0) * CFrame.Angles(rad(12), rad(20), rad(9)),
		color,
		material or Enum.Material.Slate
	)
end

function Props.crate(parent, cf, size)
	block(parent, cf, 0, size / 2, 0, size, size, size, rgb(176, 122, 72), Enum.Material.WoodPlanks)
	block(parent, cf, 0, size + 0.1, 0, size * 1.08, 0.25, size * 1.08, rgb(120, 82, 52), Enum.Material.Wood)
end

function Props.barrel(parent, cf)
	drum(parent, cf, 0, 1.3, 0, 2, 2.6, rgb(160, 100, 62), Enum.Material.WoodPlanks)
	drum(parent, cf, 0, 1.3, 0, 2.15, 0.35, rgb(70, 72, 82), Enum.Material.Metal)
end

function Props.lamp(parent, cf, glow)
	drum(parent, cf, 0, 2.4, 0, 0.45, 4.8, rgb(60, 56, 70), Enum.Material.Metal)
	ball(parent, cf, 0, 5.2, 0, 1.4, glow, Enum.Material.Neon)
end

local TOP_SHADES = { 0, 0.45, 0.15, 0.65 }
local BOTTOM_SHADES = { -0.3, 0, -0.4, -0.15 }

local function shade(color, amount)
	if amount >= 0 then
		return color:Lerp(Color3.new(1, 1, 1), amount)
	end
	return color:Lerp(Color3.new(0, 0, 0), -amount)
end

-- An eight faced cut crystal around base; four corner wedges make each pyramid. Returns the facets.
-- GemShade lets the client repaint the others when the crystal skin paints the first.
function Props.gem(parent, base, width, up, down, color, material)
	local half = width / 2
	local facets = {}
	for i = 1, 4 do
		local turn = base * CFrame.Angles(0, rad(90 * i), 0)
		for _, side in { { up, TOP_SHADES[i] }, { -down, BOTTOM_SHADES[i] } } do
			local height, amount = side[1], side[2]
			local flip = height < 0
			local cf = turn
				* CFrame.new(-half / 2, height / 2, if flip then -half / 2 else half / 2)
				* CFrame.Angles(if flip then math.pi else 0, 0, 0)
			local facet = Props.wedge(
				parent,
				Vector3.new(half, math.abs(height), half),
				cf,
				shade(color, amount),
				material,
				"CornerWedgePart"
			)
			facet.CastShadow = false
			facet:SetAttribute("GemShade", amount)
			table.insert(facets, facet)
		end
	end
	return facets
end

function Props.tuft(parent, x, z, yaw, size, color)
	for i, lean in { -0.3, 0.3 } do
		local blade = Props.wedge(
			parent,
			Vector3.new(0.3, 1.5 * size, 0.8 * size),
			Props.at(x + lean * size, z + (i - 1) * 0.3, yaw + i * 75) * CFrame.new(0, 0.7 * size, 0),
			color
		)
		blade.CastShadow = false
	end
end

return Props
