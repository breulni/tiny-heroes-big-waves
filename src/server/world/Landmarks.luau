-- The two things a player looks at most: the crystal to defend and the gate the monsters come out of.
local Props = require(script.Parent.Props)

local Landmarks = {}

local rgb = Color3.fromRGB
local rad = math.rad
local block, drum, ball = Props.block, Props.drum, Props.ball
local NEON = Enum.Material.Neon
local GOLD = rgb(255, 206, 74)
local CRYSTAL = rgb(70, 200, 255)

local function flat(part)
	part.CastShadow = false
	return part
end

-- a cube balanced on one corner: a one part gem
local function shard(parent, cf, side, color)
	local tilt = CFrame.Angles(math.rad(35.264), 0, math.rad(45))
	return flat(Props.part(parent, Vector3.one * side, cf * tilt, color, NEON))
end

function Landmarks.crystal(model, x, z, style)
	local crystal = Instance.new("Model")
	crystal.Name = "Crystal"
	crystal.Parent = model
	local base = CFrame.new(x, 0, z)
	local light = style.stone:Lerp(rgb(255, 255, 255), 0.35)

	drum(crystal, base, 0, 0.35, 0, 10, 0.7, style.stone, Enum.Material.Slate).Name = "Base"
	flat(drum(crystal, base, 0, 0.75, 0, 8.6, 0.2, GOLD, Enum.Material.Metal))
	drum(crystal, base, 0, 1.15, 0, 7.4, 0.9, light, Enum.Material.Slate)
	flat(drum(crystal, base, 0, 1.65, 0, 5.6, 0.2, rgb(120, 230, 255), NEON))
	flat(drum(crystal, base, 0, 1.75, 0, 4.4, 0.3, light, Enum.Material.Slate))
	-- four small shards on posts
	for i = 0, 3 do
		local corner = base * CFrame.Angles(0, rad(45 + 90 * i), 0) * CFrame.new(0, 0, 4.1)
		block(crystal, corner, 0, 1.6, 0, 1.1, 1.8, 1.1, style.stone, Enum.Material.Slate)
		block(crystal, corner, 0, 2.65, 0, 1.4, 0.3, 1.4, GOLD, Enum.Material.Metal)
		shard(crystal, corner * CFrame.new(0, 3.7, 0), 0.85, rgb(150, 232, 255))
	end

	-- the floating gem and its halo, which the client turns and bobs
	local floating = Props.motion(crystal, "spin", 0.9, 0.45)
	local centre = base * CFrame.new(0, 6, 0)
	local hub = flat(block(floating, centre, 0, 0, 0, 0.2, 0.2, 0.2, CRYSTAL))
	hub.Transparency = 1
	floating.PrimaryPart = hub
	local facets = Props.gem(floating, centre, 5.4, 4, 2.9, CRYSTAL, NEON)
	facets[1].Name = "Gem"
	Props.glow(hub, rgb(120, 220, 255), 20, 1.6)
	for i = 0, 2 do
		local orbit = centre * CFrame.Angles(0, rad(120 * i), 0) * CFrame.new(0, -1 + i * 0.6, 4.2)
		shard(floating, orbit, 0.6, rgb(190, 244, 255))
	end
	Props.emitter(hub, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(190, 240, 255)),
		Size = NumberSequence.new(0.8, 0),
		Lifetime = NumberRange.new(1.2, 2),
		Rate = 4,
		Speed = NumberRange.new(2, 3.5),
		SpreadAngle = Vector2.new(180, 180),
	})
	crystal.PrimaryPart = facets[1]
end

function Landmarks.gate(model, path, index, style)
	local gate = Instance.new("Model")
	gate.Name = "Spawn"
	gate:SetAttribute("Path", index)
	gate.Parent = model
	local start, nextPoint = path[1], path[2]
	local direction = Vector3.new(nextPoint[1] - start[1], 0, nextPoint[2] - start[2]).Unit
	local from = Vector3.new(start[1], 0, start[2])
	-- local -Z points down the path
	local base = CFrame.lookAt(from - direction * 2, from + direction * 8)

	for _, side in { -1, 1 } do
		local x = side * 5.6
		block(gate, base, x, 0.6, 0, 3.8, 1.2, 4.6, style.gateStone, style.gateMaterial)
		block(gate, base, x, 1.45, 0, 3, 0.5, 3.4, style.gateTrim)
		block(gate, base, x, 4.9, 0, 2.3, 6.4, 2.4, style.gateStone, style.gateMaterial)
		block(gate, base, x, 4.6, 0, 2.6, 0.5, 2.7, style.gateTrim)
		block(gate, base, x, 8.35, 0, 3, 0.7, 3.2, style.gateTrim)
		shard(gate, base * CFrame.new(x, 10, 0), 1.3, style.gateGlow)
		-- horns
		Props.part(
			gate,
			Vector3.new(0.7, 3, 0.7),
			base * CFrame.new(side * 7.3, 9.6, 0) * CFrame.Angles(0, 0, rad(-side * 38)),
			style.gateTrim
		)
		flat(block(gate, base, x - side * 1.2, 5.4, 0, 0.2, 2.6, 0.7, style.gateGlow, NEON))
		-- broken stones around the foot
		for i, spot in { { 2.4, 1.8, 1.5 }, { 2.4, -1.6, 1 } } do
			Props.rock(
				gate,
				base * CFrame.new(x + side * spot[1], 0, spot[2]) * CFrame.Angles(0, i * 2, 0),
				style.gateStone,
				spot[3],
				style.gateMaterial
			)
		end
	end
	block(gate, base, 0, 8.4, 0, 9.4, 1.1, 1.7, style.gateStone, style.gateMaterial)
	block(gate, base, 0, 9.3, 0, 5.4, 0.8, 1.4, style.gateStone, style.gateMaterial)
	ball(gate, base, 0, 10.4, -0.2, 2.4, style.gateTrim)
	for _, side in { -0.5, 0.5 } do
		ball(gate, base, side, 10.65, -1.2, 0.6, style.gateGlow, NEON)
	end

	local portal = block(gate, base, 0, 4.1, 0.6, 9, 7.6, 0.3, style.gateGlow, NEON)
	portal.Name = "Portal"
	portal.Transparency = 0.5
	portal.CastShadow = false

	-- a slow swirl in the doorway and a rune circle where the monsters step out
	local swirl = Props.motion(gate, "spin", 1.6, 0, Vector3.zAxis)
	local centre = base * CFrame.new(0, 4.1, 0.2)
	local hub = flat(ball(swirl, centre, 0, 0, 0, 1.6, rgb(255, 255, 255), NEON))
	swirl.PrimaryPart = hub
	for i = 0, 5 do
		local arm = centre * CFrame.Angles(0, 0, rad(60 * i))
		for j = 1, 2 do
			local cf = arm * CFrame.Angles(0, 0, rad(j * 28)) * CFrame.new(0, j * 1.25, 0)
			local streak = flat(
				block(swirl, cf, 0, 0, 0, 0.55, 1.3, 0.2, style.gateGlow:Lerp(rgb(255, 255, 255), 0.6), NEON)
			)
			streak.Transparency = 0.1 + j * 0.15
		end
	end
	Props.glow(hub, style.gateGlow, 16, 1.4)
end

-- Ground circle in front of a gate, drawn once per gate under the path detail.
function Landmarks.runeCircle(parent, path, style)
	local start = path[1]
	local circle = CFrame.identity
	local outer = flat(drum(parent, circle, start[1] + 1, 0.17, start[2], 7, 0.1, style.gateGlow, NEON))
	outer.Transparency = 0.45
	flat(drum(parent, circle, start[1] + 1, 0.19, start[2], 5.4, 0.1, style.gateTrim))
	flat(drum(parent, circle, start[1] + 1, 0.21, start[2], 2.4, 0.1, style.gateGlow, NEON)).Transparency =
		0.3
end

return Landmarks
