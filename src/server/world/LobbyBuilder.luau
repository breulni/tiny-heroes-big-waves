-- The lobby: a floating island plaza around the origin, ground surface at y = 0.
local Heroes = require(game:GetService("ReplicatedStorage").Shared.config.Heroes)
local Props = require(script.Parent.Props)

local LobbyBuilder = {}

local rgb = Color3.fromRGB
local rad = math.rad
local block, drum, ball = Props.block, Props.drum, Props.ball
local NEON = Enum.Material.Neon
local flat = CFrame.identity

local RADIUS = 62
local SPAWN = Vector3.new(0, 0, 34)

local STONE = rgb(232, 224, 210)
local TRIM = rgb(122, 108, 160)
local GOLD = rgb(255, 206, 74)
local WOOD = rgb(146, 96, 62)
local LEAVES = { rgb(70, 166, 72), rgb(110, 188, 62), rgb(244, 148, 178) }
local PETALS = { rgb(255, 92, 110), rgb(255, 204, 50), rgb(176, 120, 255), rgb(255, 255, 255) }

-- turned so that its front looks at the spawn
local function facingSpawn(x, y, z)
	return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(SPAWN.X, y, SPAWN.Z))
end

local function solid(part)
	part.CanCollide = true
	part.CanQuery = true
	return part
end

local function sign(part, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = rgb(40, 30, 60)
	stroke.Thickness = 4
	stroke.Parent = label
	gui.Parent = part
end

local function star(parent, cf, size, color)
	for _, turn in { 0, 45 } do
		Props.part(
			parent,
			Vector3.new(size, size, size * 0.25),
			cf * CFrame.Angles(0, 0, rad(turn)),
			color,
			NEON
		)
	end
end

local function island(model)
	local ground = solid(drum(model, flat, 0, -2, 0, RADIUS * 2, 4, rgb(116, 190, 82), Enum.Material.Grass))
	ground.Name = "Ground"
	drum(model, flat, 0, -6, 0, 116, 5, rgb(150, 108, 76), Enum.Material.Ground)
	drum(model, flat, 0, -13, 0, 94, 10, rgb(128, 108, 118), Enum.Material.Slate)
	drum(model, flat, 0, -24, 0, 66, 13, rgb(112, 94, 112), Enum.Material.Slate)
	drum(model, flat, 0, -36, 0, 36, 12, rgb(98, 82, 104), Enum.Material.Slate)
	ball(model, flat, 0, -42, 0, 20, rgb(98, 82, 104), Enum.Material.Slate)
	-- plaza and paths, each a hair above the previous so nothing flickers
	drum(model, flat, 0, -0.02, -4, 62, 0.1, TRIM).CastShadow = false
	drum(model, flat, 0, 0, -4, 58, 0.1, STONE, Enum.Material.Slate).CastShadow = false
	drum(model, flat, 0, 0.02, -4, 34, 0.1, rgb(250, 214, 150)).CastShadow = false
	block(model, flat, 0, 0.01, 33, 14, 0.1, 22, STONE, Enum.Material.Slate).CastShadow = false
	block(model, flat, 0, 0.01, -37, 14, 0.1, 18, STONE, Enum.Material.Slate).CastShadow = false

	local segments = 24
	for i = 1, segments do
		local angle = i / segments * math.pi * 2
		local radius = RADIUS - 2
		local wall = solid(
			block(
				model,
				CFrame.lookAt(
					Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius),
					Vector3.zero
				),
				0,
				12,
				0,
				2 * radius * math.tan(math.pi / segments) + 1,
				24,
				1,
				STONE
			)
		)
		wall.Name = "Wall"
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CastShadow = false
	end
end

local function portal(model)
	local cf = CFrame.new(0, 0, -47)
	for _, side in { -1, 1 } do
		block(model, cf, side * 9, 1, 0, 5, 2, 5, TRIM, Enum.Material.Slate)
		block(model, cf, side * 9, 7, 0, 3.4, 10, 3.4, STONE, Enum.Material.Cobblestone)
		ball(model, cf, side * 9, 12.4, 1.9, 1.6, GOLD, NEON)
	end
	for i = 0, 8 do
		local angle = rad(i * 22.5)
		block(
			model,
			cf * CFrame.new(math.cos(angle) * 9, 12 + math.sin(angle) * 8, 0) * CFrame.Angles(0, 0, angle),
			0,
			0,
			0,
			3.4,
			3.9,
			3.6,
			if i % 2 == 0 then STONE else TRIM,
			Enum.Material.Cobblestone
		)
	end
	local surface = block(model, cf, 0, 9, -0.3, 15, 17, 0.6, rgb(120, 110, 255), NEON)
	surface.Name = "PlayPortal"
	surface.Transparency = 0.4
	surface.CastShadow = false
	surface.CanQuery = true
	local swirl = Props.motion(model, "spin", 0.8, 0, Vector3.zAxis)
	local centre = cf * CFrame.new(0, 9, 0.3)
	swirl.PrimaryPart = ball(swirl, centre, 0, 0, 0, 1.8, rgb(255, 255, 255), NEON)
	for i = 0, 5 do
		local arm = centre * CFrame.Angles(0, 0, rad(60 * i))
		for j = 1, 3 do
			local piece = arm * CFrame.Angles(0, 0, rad(j * 24)) * CFrame.new(0, j * 1.7, i * 0.01)
			block(swirl, piece, 0, 0, 0, 0.7, 1.7, 0.2, rgb(210, 220, 255), NEON).Transparency = j * 0.18
		end
	end
	Props.glow(surface, rgb(150, 140, 255), 24, 1.5)
	for i = 1, 3 do
		block(
			model,
			cf,
			0,
			0.6 - i * 0.18,
			1.5 + i * 1.3,
			14 + i * 2,
			0.35,
			1.3,
			if i % 2 == 0 then TRIM else STONE,
			Enum.Material.Slate
		).CastShadow =
			false
	end
	local title = block(model, cf, 0, 23.6, 0, 13, 4.4, 1, TRIM)
	title.CFrame = cf * CFrame.new(0, 23.6, 0) * CFrame.Angles(0, rad(180), 0)
	sign(title, "PLAY", rgb(255, 255, 255))
end

local function fountain(model)
	local cf = CFrame.new(0, 0, -6)
	drum(model, cf, 0, 0.8, 0, 17, 1.6, TRIM, Enum.Material.Slate)
	drum(model, cf, 0, 1.65, 0, 15, 0.2, rgb(90, 200, 255), Enum.Material.Glass)
	drum(model, cf, 0, 3, 0, 4.4, 3, STONE, Enum.Material.Slate)
	drum(model, cf, 0, 4.8, 0, 9, 0.8, TRIM, Enum.Material.Slate)
	drum(model, cf, 0, 5.3, 0, 7.6, 0.2, rgb(90, 200, 255), Enum.Material.Glass)
	local shrine = drum(model, cf, 0, 7, 0, 2, 3.4, GOLD, Enum.Material.Metal)
	shrine.Name = "SummonShrine"
	shrine.CanQuery = true
	local top = cf * CFrame.new(0, 10.6, 0)
	star(model, top, 3.6, rgb(255, 222, 90))
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 220, 130)
	light.Range = 22
	light.Brightness = 1.2
	light.Parent = shrine
	local orbit = Props.motion(model, "spin", 0.5, 0.3)
	local hub = block(orbit, cf, 0, 8.6, 0, 0.2, 0.2, 0.2, GOLD)
	hub.Transparency = 1
	orbit.PrimaryPart = hub
	for i = 0, 5 do
		local angle = rad(i * 60 + 30)
		star(
			orbit,
			cf * CFrame.new(math.cos(angle) * 6.4, 7.6 + (i % 2) * 2.2, math.sin(angle) * 6.4),
			1.2,
			if i % 2 == 0 then rgb(255, 240, 150) else rgb(170, 220, 255)
		)
	end
	-- jets arcing from the upper bowl into the pool
	for i = 0, 5 do
		local turn = cf * CFrame.Angles(0, rad(i * 60), 0)
		for j, drop in { { 5, 5.5, 0.7 }, { 6, 5, 0.65 }, { 6.8, 3.8, 0.55 }, { 7.2, 2.4, 0.5 } } do
			local bead = ball(model, turn, 0, drop[2], drop[1], drop[3], rgb(150, 224, 255), NEON)
			bead.Transparency = 0.15 + j * 0.08
		end
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(rgb(255, 230, 140))
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Lifetime = NumberRange.new(1.5, 2.5)
	emitter.Rate = 6
	emitter.Speed = NumberRange.new(2, 4)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = shrine
	local title = block(model, cf, 0, 1, 8.7, 8, 1.8, 0.4, TRIM)
	title.CFrame = cf * CFrame.new(0, 1, 8.6) * CFrame.Angles(0, rad(180), 0)
	sign(title, "SUMMON", rgb(255, 222, 90))
end

local function stall(model)
	local cf = facingSpawn(43, 0, -2)
	local counter = block(model, cf, 0, 1.7, -1.6, 12, 3.4, 2.4, WOOD, Enum.Material.WoodPlanks)
	counter.Name = "ShopStall"
	counter.CanQuery = true
	block(model, cf, 0, 3.55, -1.6, 12.8, 0.3, 3, rgb(232, 196, 130), Enum.Material.Wood)
	for _, x in { -6, 6 } do
		for _, z in { -2.6, 3 } do
			block(model, cf, x, 4.5, z, 0.6, 9, 0.6, WOOD, Enum.Material.Wood)
		end
	end
	block(model, cf, 0, 3, 3.2, 12, 6, 0.5, rgb(188, 132, 88), Enum.Material.WoodPlanks)
	for i = 0, 6 do
		Props.part(
			model,
			Vector3.new(2, 0.5, 7.4),
			cf * CFrame.new(-6 + i * 2, 9.3, 0) * CFrame.Angles(rad(-12), 0, 0),
			if i % 2 == 0 then rgb(232, 72, 86) else rgb(255, 248, 236),
			Enum.Material.Fabric
		)
	end
	local title = block(model, cf, 0, 11.6, -3.2, 8, 2.6, 0.5, TRIM)
	sign(title, "SHOP", rgb(255, 255, 255))
	for i, x in { -4, -1.4, 1.4, 4 } do
		if i % 2 == 0 then
			ball(model, cf, x, 4.5, -1.6, 1.6, PETALS[i])
		else
			block(model, cf, x, 4.4, -1.6, 1.4, 1.4, 1.4, PETALS[i])
		end
	end
	Props.crate(model, cf * CFrame.new(-8.4, 0, 0), 2.6)
	Props.barrel(model, cf * CFrame.new(8.2, 0, -1))
end

local function board(model)
	local cf = facingSpawn(-44, 0, -2)
	local face = block(model, cf, 0, 8, 0, 15, 10, 0.8, rgb(44, 40, 70))
	face.Name = "EndlessBoard"
	face.CanQuery = true
	for _, x in { -8.2, 8.2 } do
		block(model, cf, x, 7, 0, 1.2, 14, 1.2, WOOD, Enum.Material.Wood)
		ball(model, cf, x, 14.6, 0, 1.8, GOLD, NEON)
	end
	block(model, cf, 0, 2.7, -0.2, 15.6, 0.6, 1.2, GOLD, Enum.Material.Metal)
	block(model, cf, 0, 13.3, -0.2, 15.6, 0.6, 1.2, GOLD, Enum.Material.Metal)
	local title = block(model, cf, 0, 15.2, 0, 11, 2.4, 0.6, TRIM)
	sign(title, "ENDLESS", rgb(255, 222, 90))
end

local function pedestals(model)
	local folder = Instance.new("Folder")
	folder.Name = "HeroPedestals"
	folder.Parent = model
	local angles = { -64, -51, -38, -25, 25, 38, 51, 64 }
	for i, heroId in Heroes.ORDER do
		local angle = rad(angles[i])
		local x, z = math.sin(angle) * 36, -4 - math.cos(angle) * 36
		drum(model, flat, x, 0.3, z, 6.4, 0.6, TRIM, Enum.Material.Slate)
		-- a block, so that a hero can be put on top with CFrame * (0, Size.Y / 2, 0), facing the plaza
		local stand = Props.part(
			folder,
			Vector3.new(3.8, 1.8, 3.8),
			CFrame.lookAt(Vector3.new(x, 1.3, z), Vector3.new(0, 1.3, -4)),
			STONE,
			Enum.Material.Slate
		)
		stand.Name = heroId
		drum(model, flat, x, 0.75, z, 5.6, 0.3, GOLD, Enum.Material.Metal)
	end
end

-- tiles, flower beds, hedges and bunting that turn the flat lawn into a festival square
local function plaza(model)
	local centre = Vector3.new(0, 0, -4)
	local function radial(angle, radius)
		local spot = centre + Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius)
		return CFrame.lookAt(spot, centre)
	end
	for i = 1, 32 do
		local angle = i / 32 * math.pi * 2
		block(
			model,
			radial(angle, 26.6),
			0,
			0.04,
			0,
			4.6,
			0.1,
			3.6,
			if i % 2 == 0 then rgb(255, 188, 92) else rgb(122, 196, 236),
			Enum.Material.Slate
		).CastShadow =
			false
	end
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		local cf = radial(angle, 14.5)
		block(model, cf, 0, 0.05, 0, 2.4, 0.1, 6, TRIM).CastShadow = false
		block(model, cf * CFrame.new(0, 0, -5), 0, 0.055, 0, 2.6, 0.1, 2.6, GOLD).CastShadow = false
		drum(model, radial(angle + rad(22.5), 20), 0, 0.05, 0, 3, 0.1, rgb(255, 150, 170)).CastShadow = false
	end
	-- low stones and hedges along the rim of the island
	for i = 1, 40 do
		local angle = i / 40 * math.pi * 2
		local cf = radial(angle, 1)
		local spot = Vector3.new(math.sin(angle) * 60, 0, math.cos(angle) * 60)
		cf = CFrame.lookAt(spot, Vector3.zero)
		block(
			model,
			cf,
			0,
			0.6,
			0,
			5.4,
			1.2 + (i % 2) * 0.5,
			2,
			if i % 2 == 0 then STONE else TRIM,
			Enum.Material.Cobblestone
		).CastShadow =
			false
	end
	-- round flower beds where the lawn is widest
	for i, spot in { { -22, 26 }, { 22, 26 }, { -44, 18 }, { 44, 22 }, { -30, -40 }, { 30, -40 } } do
		local cf = CFrame.new(spot[1], 0, spot[2])
		drum(model, cf, 0, 0.3, 0, 8.4, 0.6, STONE, Enum.Material.Cobblestone).CastShadow = false
		drum(model, cf, 0, 0.62, 0, 7, 0.2, rgb(128, 86, 58), Enum.Material.Ground).CastShadow = false
		for j = 0, 5 do
			local a = rad(j * 60 + i * 20)
			ball(model, cf, math.cos(a) * 2.4, 1.1, math.sin(a) * 2.4, 1.5, PETALS[(i + j % 2) % 4 + 1])
		end
		ball(model, cf, 0, 1.5, 0, 3, LEAVES[i % 2 + 1])
	end
	for _, patch in
		{
			{ -30, 28, 20 },
			{ 30, 30, 22 },
			{ -48, -24, 16 },
			{ 46, -26, 18 },
			{ 26, -46, 14 },
			{ -22, 46, 13 },
		}
	do
		local y = -0.038 + patch[3] * 0.0004
		drum(model, flat, patch[1], y, patch[2], patch[3], 0.1, rgb(138, 206, 84), Enum.Material.Grass).CastShadow =
			false
	end
	for i = 1, 40 do
		local angle = i * 2.4
		local radius = 33 + (i * 7) % 24
		local x, z = math.sin(angle) * radius, math.cos(angle) * radius
		if math.abs(x) > 9 then
			Props.tuft(model, x, z, i * 37, 1 + i % 3 * 0.2, rgb(78, 156, 56))
		end
	end
end

-- little triangle flags on a sagging line between two points
local function bunting(model, from, to)
	local colors = { rgb(232, 72, 86), rgb(255, 206, 74), rgb(90, 180, 255), rgb(150, 220, 110) }
	local previous = from
	for i = 1, 8 do
		local t = i / 8
		local point = from:Lerp(to, t) - Vector3.new(0, math.sin(t * math.pi) * 2.2, 0)
		local cf = CFrame.lookAt((previous + point) / 2, point)
		block(model, cf, 0, 0, 0, 0.15, 0.15, (point - previous).Magnitude, rgb(90, 70, 60)).CastShadow =
			false
		if i < 8 then
			for _, side in { -1, 1 } do
				local flag = Props.wedge(
					model,
					Vector3.new(0.15, 1.5, 0.7),
					CFrame.lookAt(point, point + (to - from).Unit)
						* CFrame.new(0, -0.8, side * 0.35)
						* CFrame.Angles(0, if side > 0 then 0 else math.pi, math.pi),
					colors[i % 4 + 1],
					Enum.Material.Fabric
				)
				flag.CastShadow = false
			end
		end
		previous = point
	end
end

local function banners(model)
	local posts = {}
	for i, spot in { { -20, 24 }, { 20, 24 }, { -27, -30 }, { 27, -30 } } do
		local x, z = spot[1], spot[2]
		drum(model, flat, x, 6, z, 0.7, 12, WOOD, Enum.Material.Wood)
		ball(model, flat, x, 12.4, z, 1.3, GOLD, NEON)
		block(
			model,
			flat,
			x,
			9,
			z + 0.5,
			3,
			4.6,
			0.2,
			if i % 2 == 0 then rgb(232, 72, 86) else TRIM,
			Enum.Material.Fabric
		)
		star(model, CFrame.new(x, 9.3, z + 0.7), 1.1, rgb(255, 230, 130))
		posts[i] = Vector3.new(x, 11.8, z)
	end
	bunting(model, posts[1], posts[3])
	bunting(model, posts[2], posts[4])
end

local function balloon(model, x, y, z, main, stripe, speed)
	local float = Props.motion(model, "bob", speed, 2)
	local cf = CFrame.new(x, y, z)
	float.PrimaryPart = ball(float, cf, 0, 0, 0, 18, main)
	-- slim upright bands poke out of the envelope as stripes
	for i = 0, 3 do
		drum(
			float,
			cf * CFrame.Angles(0, rad(i * 45), 0) * CFrame.Angles(0, 0, rad(90)),
			0,
			0,
			0,
			18.2,
			1.6,
			stripe
		)
	end
	drum(float, cf, 0, -9, 0, 7, 2.4, stripe)
	for _, dx in { -1.8, 1.8 } do
		for _, dz in { -1.8, 1.8 } do
			block(float, cf, dx, -12.5, dz, 0.2, 5.4, 0.2, rgb(90, 70, 60))
		end
	end
	block(float, cf, 0, -16, 0, 4.8, 3, 4.8, WOOD, Enum.Material.WoodPlanks)
	block(float, cf, 0, -14.4, 0, 5.3, 0.5, 5.3, GOLD)
end

local function waterfall(model, angle)
	local spot = Vector3.new(math.sin(angle) * 62, 0, math.cos(angle) * 62)
	local cf = CFrame.lookAt(spot, spot * 2)
	local water = rgb(110, 206, 255)
	drum(model, cf, 0, 0.15, 5, 11, 0.2, water, Enum.Material.Glass).CastShadow = false
	for i, strip in { { -3, 30 }, { 0, 36 }, { 3, 27 } } do
		local sheet =
			block(model, cf, strip[1], -strip[2] / 2, -0.6 - i * 0.1, 3.1, strip[2], 0.4, water, NEON)
		sheet.Transparency = 0.35
		sheet.CastShadow = false
	end
	local mist = block(model, cf, 0, -34, -2, 8, 1, 2, water)
	mist.Transparency = 1
	Props.emitter(mist, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(220, 244, 255)),
		Size = NumberSequence.new(4, 8),
		Transparency = NumberSequence.new(0.5, 1),
		Lifetime = NumberRange.new(2, 3),
		Rate = 4,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(60, 60),
	})
end

local function skyline(model)
	balloon(model, -74, 30, -96, rgb(232, 72, 86), rgb(255, 224, 120), 0.6)
	balloon(model, 82, 44, -110, rgb(70, 150, 240), rgb(255, 255, 255), 0.45)
	balloon(model, 108, 22, 20, rgb(255, 170, 50), rgb(150, 92, 196), 0.5)
	waterfall(model, rad(125))
	waterfall(model, rad(-118))
	-- a windmill and two cottages on their own rocks, far behind the portal
	for _, islet in
		{ { -34, -6, -118, 28, "mill" }, { 46, 2, -106, 24, "house" }, { -112, 6, -20, 24, "house" } }
	do
		local cf = CFrame.new(islet[1], islet[2], islet[3])
		local size = islet[4]
		drum(model, cf, 0, -1.5, 0, size, 3, rgb(116, 190, 82), Enum.Material.Grass)
		drum(model, cf, 0, -5, 0, size * 0.72, 4, rgb(128, 108, 118), Enum.Material.Slate)
		drum(model, cf, 0, -10, 0, size * 0.4, 6, rgb(112, 94, 112), Enum.Material.Slate)
		ball(model, cf, 0, -13, 0, size * 0.2, rgb(98, 82, 104), Enum.Material.Slate)
		Props.tree(model, cf * CFrame.new(size * 0.3, 0, size * 0.15), LEAVES[3], 1.2)
		if islet[5] == "house" then
			Props.cottage(model, cf * CFrame.new(-2, 0, -2), rgb(250, 232, 200), rgb(224, 74, 66), true)
		else
			drum(model, cf, -2, 6, -2, 7, 12, rgb(248, 236, 208), Enum.Material.Brick)
			ball(model, cf, -2, 12.4, -2, 7.6, rgb(198, 70, 60))
			local hub = cf * CFrame.new(-2, 10.5, 2.2)
			local sails = Props.motion(model, "spin", 0.5, 0, Vector3.zAxis)
			sails.PrimaryPart = ball(sails, hub, 0, 0, 0, 1.6, WOOD)
			for i = 0, 3 do
				local arm = hub * CFrame.Angles(0, 0, rad(90 * i + 20))
				block(sails, arm, 0, 4.4, 0.3, 0.5, 8.8, 0.4, WOOD, Enum.Material.Wood)
				block(sails, arm, 1.2, 5.2, 0.2, 2, 6.4, 0.15, rgb(255, 250, 235), Enum.Material.Fabric)
			end
		end
	end
end

local function scenery(model)
	local rng = Random.new(77)
	for i, spot in
		{
			{ -24, 50 },
			{ -40, 36 },
			{ -50, 22 },
			{ 24, 50 },
			{ 40, 36 },
			{ 50, 22 },
			{ -54, -18 },
			{ -44, -34 },
			{ 54, -18 },
			{ 44, -34 },
			{ -24, -50 },
			{ 24, -50 },
		}
	do
		Props.tree(model, Props.at(spot[1], spot[2], i * 47), LEAVES[i % 3 + 1], rng:NextNumber(0.9, 1.35))
	end
	for _, lamp in { { -9, 24 }, { 9, 24 }, { -9, -34 }, { 9, -34 }, { -30, 18 }, { 30, 18 } } do
		Props.lamp(model, Props.at(lamp[1], lamp[2]), rgb(255, 226, 140))
	end
	for _, f in { { -15, 46, 20 }, { 15, 46, -20 }, { -52, 4, 85 }, { 52, 10, -78 } } do
		Props.fence(model, Props.at(f[1], f[2], f[3]), 10, rgb(250, 244, 230))
	end
	for i = 1, 44 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(36, 57)
		local x, z = math.sin(angle) * radius, math.cos(angle) * radius
		-- keep the walkway, the portal, the board and the stall clear
		if math.abs(x) > 10 and not (math.abs(x) > 34 and z > -16 and z < 12) then
			Props.flower(model, Props.at(x, z, i * 31), PETALS[rng:NextInteger(1, #PETALS)])
		end
	end
	for i, spot in
		{
			{ -33, 46 },
			{ 33, 46 },
			{ -56, 10 },
			{ 56, 12 },
			{ -56, -12 },
			{ 56, -8 },
			{ -34, -46 },
			{ 34, -46 },
			{ -16, -52 },
			{ 16, -52 },
		}
	do
		Props.bush(model, Props.at(spot[1], spot[2], i * 53), LEAVES[i % 2 + 1], 1.1)
	end
	-- little islets and clouds give the float its height
	for _, islet in { { -100, -14, -60, 22 }, { 108, 4, -44, 18 }, { -90, 8, 50, 14 }, { 44, 20, -120, 26 } } do
		local cf = CFrame.new(islet[1], islet[2], islet[3])
		drum(model, cf, 0, -1.5, 0, islet[4], 3, rgb(116, 190, 82), Enum.Material.Grass)
		drum(model, cf, 0, -5, 0, islet[4] * 0.72, 4, rgb(128, 108, 118), Enum.Material.Slate)
		drum(model, cf, 0, -9, 0, islet[4] * 0.42, 4, rgb(112, 94, 112), Enum.Material.Slate)
		ball(model, cf, 0, -11, 0, islet[4] * 0.22, rgb(98, 82, 104), Enum.Material.Slate)
		Props.tree(model, cf, LEAVES[1], islet[4] / 16)
	end
	for _, cloud in
		{
			{ -110, -34, 30 },
			{ 90, -44, 60 },
			{ -40, -60, -110 },
			{ 120, -20, -100 },
			{ -130, 30, -130 },
			{ 20, -50, 120 },
		}
	do
		for i, puff in { { 0, 0, 22 }, { 13, -2, 16 }, { -13, -3, 15 } } do
			local part = ball(
				model,
				flat,
				cloud[1] + puff[1],
				cloud[2] + puff[2],
				cloud[3] + i,
				puff[3],
				rgb(255, 255, 255)
			)
			part.CastShadow = false
		end
	end
end

function LobbyBuilder.build()
	local model = Instance.new("Model")
	model.Name = "Lobby"

	island(model)
	portal(model)
	fountain(model)
	stall(model)
	board(model)
	pedestals(model)
	plaza(model)
	banners(model)
	skyline(model)
	scenery(model)

	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(SPAWN.X, 0.1, SPAWN.Z)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = GOLD
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = model

	-- Never streamed out: the client hangs its hero statues and prompts in here, and those would not come back.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = CFrame.new()
	return model
end

return LobbyBuilder
