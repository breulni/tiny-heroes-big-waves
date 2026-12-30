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
	for i, spot in { { -3, 6, 2.2 }, { 3, 10, 1.6 }, { -1, 13, 1.2 }, { 4, 4, 1 } } do
		star(model, cf * CFrame.new(spot[1], spot[2], 0.3 + i * 0.02), spot[3], rgb(230, 240, 255))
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
	for i = 0, 5 do
		local angle = rad(i * 60 + 30)
		star(
			model,
			cf * CFrame.new(math.cos(angle) * 6.4, 7.6 + (i % 2) * 2.2, math.sin(angle) * 6.4),
			1.2,
			if i % 2 == 0 then rgb(255, 240, 150) else rgb(170, 220, 255)
		)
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

	model.WorldPivot = CFrame.new()
	return model
end

return LobbyBuilder
