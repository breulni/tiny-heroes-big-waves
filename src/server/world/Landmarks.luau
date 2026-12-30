-- The things a player looks at most: the crystal to defend, the gates the monsters come out of and the seals
-- on gates that break open later in the run.
local Props = require(script.Parent.Props)

local Landmarks = {}

local rgb = Color3.fromRGB
local rad = math.rad
local block, drum = Props.block, Props.drum
local NEON = Enum.Material.Neon
local CRYSTAL = rgb(70, 200, 255)
local PORTAL_TEXTURE = "rbxasset://textures/particles/forcefield_vortex_main.dds"
local GATE_SCALE = 1
-- the doorway in prop/Gate, at scale 1
local DOOR = { width = 8.4, height = 10.6, y = 5.3 }
-- A gate seen from the side is a thin slab, so it turns this far towards the camera.
local TURN_TO_CAMERA = 0.55

local function flat(part)
	part.CastShadow = false
	return part
end

local function hubPart(parent, cf)
	local hub = flat(block(parent, cf, 0, 0, 0, 0.2, 0.2, 0.2, CRYSTAL))
	hub.Transparency = 1
	return hub
end

-- Splits prop/Crystal in its altar and the floating stone; they are separate meshes in the library.
local function crystalMeshes(parent, base, scale)
	local model = Props.mesh(parent, "Crystal", base, scale)
	if not model then
		return nil
	end
	local parts = {}
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			table.insert(parts, part)
		end
	end
	if #parts < 2 then
		return nil
	end
	table.sort(parts, function(a, b)
		return a.Position.Y > b.Position.Y
	end)
	return parts[1]
end

function Landmarks.crystal(model, x, z, style)
	local crystal = Instance.new("Model")
	crystal.Name = "Crystal"
	crystal.Parent = model
	local base = CFrame.new(x, 0, z)

	-- a plaza of old flagstones hides where the roads end
	flat(drum(crystal, base, 0, 0.11, 0, 15.5, 0.2, style.pathEdge, style.kerbMaterial))
	flat(drum(crystal, base, 0, 0.13, 0, 14, 0.22, CRYSTAL:Lerp(rgb(10, 20, 40), 0.45), NEON))
	flat(drum(crystal, base, 0, 0.15, 0, 13.3, 0.24, style.stone, style.kerbMaterial))

	local floating = Props.motion(crystal, "spin", 0.5, 0.45)
	local gem = crystalMeshes(crystal, base * CFrame.new(0, 0.25, 0), 1.1)
	local centre = base * CFrame.new(0, 7.5, 0)
	local hub
	if gem then
		gem.Size *= 1.5
		centre = CFrame.new(x, 6 + gem.Size.Y / 2, z)
		gem.CFrame = centre * gem.CFrame.Rotation
		hub = hubPart(floating, centre)
		-- a textured mesh ignores Color, and crystal skins paint this one
		gem.TextureID = ""
		gem.Material = Enum.Material.Glass
		gem.Color = CRYSTAL
		gem.CastShadow = false
		gem.Parent = floating
	else
		drum(crystal, base, 0, 0.9, 0, 9, 1.8, style.stone, Enum.Material.Slate)
		drum(crystal, base, 0, 2, 0, 6.5, 1, style.stone, Enum.Material.Slate)
		hub = hubPart(floating, centre)
		gem = Props.gem(floating, centre, 5, 5, 3.4, CRYSTAL, NEON)[1]
	end
	gem.Name = "Gem"
	floating.PrimaryPart = hub
	Props.glow(hub, rgb(110, 215, 255), 26, 2.2)
	Props.emitter(hub, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(170, 235, 255)),
		LightEmission = 1,
		Size = NumberSequence.new(0.9, 0),
		Lifetime = NumberRange.new(1.4, 2.4),
		Rate = 5,
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180),
	})
	crystal.PrimaryPart = gem
end

-- Where a gate stands and which way it looks; local -Z points out of the doorway.
local function gateFrame(path)
	local start, nextPoint = path[1], path[2]
	local direction = Vector3.new(nextPoint[1] - start[1], 0, nextPoint[2] - start[2]).Unit
	local facing = direction
	if math.abs(direction.X) > 0.5 then
		facing = (direction + Vector3.zAxis * TURN_TO_CAMERA).Unit
	end
	local from = Vector3.new(start[1], 0, start[2]) - direction * 2
	return CFrame.lookAt(from, from + facing), direction
end

local function portal(gate, base, style)
	local surface = flat(
		block(
			gate,
			base,
			0,
			DOOR.y * GATE_SCALE,
			0,
			DOOR.width * GATE_SCALE,
			DOOR.height * GATE_SCALE,
			0.4,
			style.gateGlow:Lerp(rgb(0, 0, 0), 0.35),
			NEON
		)
	)
	surface.Name = "Portal"
	-- the swirl turns in front of it
	local swirl = Props.motion(gate, "spin", 0.9, 0, Vector3.zAxis)
	local disc =
		flat(block(swirl, base, 0, DOOR.y * GATE_SCALE, -0.35, DOOR.width, DOOR.width, 0.1, style.gateGlow))
	disc.Transparency = 1
	swirl.PrimaryPart = disc
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Front
	decal.Texture = PORTAL_TEXTURE
	decal.Color3 = style.gateGlow:Lerp(rgb(255, 255, 255), 0.5)
	decal.Parent = disc
	return surface
end

function Landmarks.gate(model, path, index, style)
	local gate = Instance.new("Model")
	gate.Name = "Spawn"
	gate:SetAttribute("Path", index)
	gate.Parent = model
	local base, direction = gateFrame(path)

	-- scorched ground where the horde steps out
	local spot = Vector3.new(path[1][1], 0, path[1][2]) + direction * 2
	flat(
		drum(
			gate,
			CFrame.new(spot),
			0,
			0.12,
			0,
			13,
			0.2,
			style.gateGlow:Lerp(rgb(0, 0, 0), 0.72),
			Enum.Material.Basalt
		)
	)
	if not Props.mesh(gate, "Gate", base, GATE_SCALE) then
		for _, side in { -1, 1 } do
			block(gate, base, side * 6, 5.5, 0, 3.6, 11, 4, style.gateStone, style.gateMaterial)
		end
		block(gate, base, 0, 11.6, 0, 16.5, 2.6, 4.4, style.gateStone, style.gateMaterial)
	end
	local surface = portal(gate, base, style)
	gate.PrimaryPart = surface
	Props.glow(surface, style.gateGlow, 20, 1)
end

-- What still blocks a gate: a rock fall with chains across it. The client blows this model up when the gate
-- opens. The pieces in Ground lie flat on the road and are better faded than thrown.
function Landmarks.seal(model, path, index, style)
	local seal = Instance.new("Model")
	seal.Name = "Seal"
	seal:SetAttribute("Path", index)
	seal.Parent = model
	local base = gateFrame(path)
	local rock = style.sealRock
	local wall = block(
		seal,
		base,
		0,
		DOOR.y,
		-0.9,
		DOOR.width + 0.6,
		DOOR.height,
		0.8,
		style.gateStone:Lerp(rgb(0, 0, 0), 0.45),
		style.gateMaterial
	)
	wall.Name = "Wall"
	seal.PrimaryPart = wall
	local pile = {
		{ -2.6, 0, -2.6, 0.75, 20 },
		{ 2.7, 0, -2.4, 0.8, 130 },
		{ 0, 2.4, -2, 0.7, 75 },
		{ 0.4, 0, -4.8, 0.55, 200 },
	}
	for _, p in pile do
		local cf = base * CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, rad(p[5]), 0)
		if not (rock and Props.mesh(seal, rock, cf, p[4])) then
			Props.rock(seal, cf, style.kerbAlt, p[4] * 2.4, style.kerbMaterial)
		end
	end
	for _, tilt in { -34, 34 } do
		local chain = block(
			seal,
			base * CFrame.new(0, 5.6, -4.2) * CFrame.Angles(0, 0, rad(tilt)),
			0,
			0,
			0,
			13,
			0.7,
			0.35,
			rgb(58, 56, 64),
			Enum.Material.DiamondPlate
		)
		chain.Name = "Chain"
	end
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = seal
	return ground
end

return Landmarks
