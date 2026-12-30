-- The lobby: the courtyard of a citadel at dusk. Ground surface at y = 0, spawn in the south looking north (-Z):
-- down the hall of champions to the portal, with the citadel on its crag behind it.
-- Self contained on purpose: the map themes own Props and may change it.
local Shared = game:GetService("ReplicatedStorage").Shared
local Heroes = require(Shared.config.Heroes)
local Models = require(Shared.Models)

local LobbyBuilder = {}

local rgb = Color3.fromRGB
local rad = math.rad
local Material = Enum.Material
local flat = CFrame.identity

local SPAWN = Vector3.new(0, 0, 30)
local HALF_X, NORTH, SOUTH = 48, -48, 48
local WALK = 9 -- half width of the walk
local STAGE = 2.4 -- height of the terrace the portal stands on
local PORTAL_Z = -37
local CROSS_Z = 5.5 -- the side path to the altar and the shop

local STONE = rgb(66, 69, 84)
local SLAB = rgb(92, 95, 112)
local DARK = rgb(40, 42, 54)
local IRON = rgb(30, 32, 42)
local OLD_GOLD = rgb(120, 92, 48)
local GOLD = rgb(255, 190, 70)
local FIRE = rgb(255, 140, 56)
local CRYSTAL = rgb(80, 200, 255)
local TITLE_FONT = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold)

local function part(parent, size, cf, color, material, shape)
	local item = Instance.new("Part")
	item.Shape = shape or Enum.PartType.Block
	item.Size = size
	item.CFrame = cf
	item.Color = color
	item.Material = material or Material.Slate
	item.Anchored = true
	item.CanCollide = false
	item.CanTouch = false
	item.CanQuery = false
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.CastShadow = false
	item.Parent = parent
	return item
end

local function block(parent, base, x, y, z, sx, sy, sz, color, material)
	return part(parent, Vector3.new(sx, sy, sz), base * CFrame.new(x, y, z), color, material)
end

local function drum(parent, base, x, y, z, diameter, height, color, material)
	local cf = base * CFrame.new(x, y, z) * CFrame.Angles(0, 0, rad(90))
	return part(parent, Vector3.new(height, diameter, diameter), cf, color, material, Enum.PartType.Cylinder)
end

local function solid(item)
	item.CanCollide = true
	item.CanQuery = true
	return item
end

-- an unseen part: a wall, or the place where a light, an emitter or a prompt lives
local function ghost(parent, name, size, cf)
	local item = part(parent, size, cf, IRON)
	item.Name = name
	item.Transparency = 1
	return item
end

local function prop(parent, key, cf, scale, shadow)
	-- meshes are generated one by one, a missing one leaves an empty spot instead of an error
	if Models.has("prop/" .. key) then
		return Models.place(parent, key, cf, scale, shadow == true)
	end
	return nil
end

-- turned so that its front looks at (tx, tz)
local function facing(x, y, z, tx, tz)
	return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(tx, y, tz))
end

local function light(parent, color, range, brightness)
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Range = range
	lamp.Brightness = brightness
	lamp.Shadows = false
	lamp.Parent = parent
end

local function emitter(parent, properties)
	local item = Instance.new("ParticleEmitter")
	for key, value in properties do
		item[key] = value
	end
	item.Parent = parent
end

-- transparency that fades in and out around `middle`
local function fade(middle)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, middle),
		NumberSequenceKeypoint.new(0.7, middle),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function write(face, text, color, height)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20 -- TextScaled stops at 100 pixels
	gui.LightInfluence = 0
	gui.Brightness = 1.2
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.92, height or 0.9)
	label.BackgroundTransparency = 1
	label.FontFace = TITLE_FONT
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = face
end

-- a plate of dark iron in an old gold frame
local function plaque(parent, cf, width, height, text)
	block(parent, cf, 0, 0, 0.12, width + 0.5, height + 0.5, 0.4, OLD_GOLD, Material.Metal)
	local face = block(parent, cf, 0, 0, 0, width, height, 0.5, IRON, Material.Metal)
	write(face, text, GOLD)
end

-- stands beside the hall, where the first hero does not hide it from the spawn
local function signpost(parent, side, text)
	local cf = facing(side * 29.5, 0, 15, SPAWN.X, SPAWN.Z + 8)
	for _, x in { -4, 4 } do
		block(parent, cf, x, 2.6, 0.5, 0.6, 5.2, 0.6, IRON, Material.Metal)
	end
	plaque(parent, cf * CFrame.new(0, 3.8, 0), 9, 3, text)
end

-- A group the client moves (client/world/Ambience); it turns around `centre`.
local function motion(parent, centre, speed, amplitude, axis)
	local model = Instance.new("Model")
	model.Name = "Motion"
	model:SetAttribute("Motion", "spin")
	model:SetAttribute("Speed", speed)
	model:SetAttribute("Amplitude", amplitude)
	model:SetAttribute("Axis", axis)
	model.PrimaryPart = ghost(model, "Hub", Vector3.one * 0.2, centre)
	model:AddTag("AmbientMotion")
	model.Parent = parent
	return model
end

local function ground(model)
	local depth = SOUTH - NORTH
	local floor = solid(block(model, flat, 0, -3, 0, HALF_X * 2, 6, depth, STONE, Material.Cobblestone))
	floor.Name = "Ground"
	-- every layer lies a hair above the previous one so nothing flickers
	block(model, flat, 0, 0.01, 2, WALK * 2 + 1.2, 0.1, 64, OLD_GOLD, Material.Metal)
	block(model, flat, 0, 0.03, 2, WALK * 2, 0.1, 64, SLAB, Material.Slate)
	block(model, flat, 0, 0.05, 2, 7.6, 0.1, 64, OLD_GOLD, Material.Fabric)
	block(model, flat, 0, 0.07, 2, 6.8, 0.1, 64, rgb(128, 26, 32), Material.Fabric)
	for _, side in { -1, 1 } do
		block(model, flat, side * 22, 0.02, CROSS_Z, 26, 0.1, 6, SLAB, Material.Slate)
		drum(model, flat, side * 35, 0.03, CROSS_Z, 25.2, 0.1, OLD_GOLD, Material.Metal)
		drum(model, flat, side * 35, 0.05, CROSS_Z, 24, 0.1, DARK, Material.Slate)
	end
	-- where players arrive
	drum(model, flat, SPAWN.X, 0.09, SPAWN.Z, 13, 0.1, OLD_GOLD, Material.Metal)
	drum(model, flat, SPAWN.X, 0.11, SPAWN.Z, 12, 0.1, DARK, Material.Slate)
	drum(model, flat, SPAWN.X, 0.13, SPAWN.Z, 9.4, 0.1, CRYSTAL, Material.Neon)
	drum(model, flat, SPAWN.X, 0.15, SPAWN.Z, 9, 0.1, SLAB, Material.Slate)

	light(
		ghost(model, "SpawnLight", Vector3.one, CFrame.new(SPAWN) + Vector3.new(0, 9, 0)),
		rgb(130, 160, 255),
		28,
		0.8
	)

	-- the terrace of the portal, three steps up
	for i = 1, 3 do
		local y, front = i * STAGE / 3, -29.5 + (3 - i) * 1.8
		local step =
			block(model, flat, 0, y - 0.4, (front + NORTH) / 2, 60 - i * 3, 0.8, front - NORTH, STONE)
		solid(step).Name = "Step"
		block(model, flat, 0, y - 0.12, front + 0.03, 60 - i * 3, 0.24, 0.1, OLD_GOLD, Material.Metal)
	end
end

local function walls(model)
	local middle, depth = (NORTH + SOUTH) / 2, SOUTH - NORTH
	local brick = Material.Cobblestone
	local function wall(cf, length, height)
		local item = solid(block(model, cf, 0, height / 2, 0, length, height, 4, STONE, brick))
		item.Name = "Wall"
		item.CastShadow = true
		block(model, cf, 0, height + 0.4, 0, length, 0.8, 4.8, DARK)
		for i = 1, math.floor(length / 9) do
			local x = -length / 2 + (i - 0.5) * length / math.floor(length / 9)
			block(model, cf, x, height + 2, 0, 4, 2.4, 3.4, STONE, brick)
		end
	end
	for _, side in { -1, 1 } do
		wall(CFrame.new(side * (HALF_X + 2), 0, middle) * CFrame.Angles(0, rad(90), 0), depth, 11)
		-- nobody climbs over the battlements or drops off the terrace
		local cf = CFrame.new(side * (HALF_X + 0.5), 25, middle)
		solid(ghost(model, "Barrier", Vector3.new(1, 50, depth), cf)).CanQuery = false
		local across = CFrame.new(0, 25, if side < 0 then NORTH + 1 else SOUTH - 0.5)
		solid(ghost(model, "Barrier", Vector3.new(HALF_X * 2, 50, 1), across)).CanQuery = false
		for _, z in { NORTH, SOUTH } do
			local x = side * (HALF_X + 2)
			drum(model, flat, x, 9, z, 14, 30, STONE, brick).CastShadow = true
			drum(model, flat, x, 25, z, 16.5, 3, DARK, brick)
			drum(model, flat, x, 27.5, z, 13, 2, STONE, brick)
		end
	end
	wall(CFrame.new(0, 0, SOUTH + 2), HALF_X * 2, 11)
	-- a low parapet on the north side keeps the view of the citadel open
	for _, side in { -1, 1 } do
		block(model, flat, side * 29, 1.6, NORTH + 1, 36, 3.2, 2, STONE, brick)
		block(model, flat, side * 29, 3.4, NORTH + 1, 36, 0.5, 2.6, DARK)
	end
end

local function portal(model)
	local cf = CFrame.new(0, STAGE, PORTAL_Z) * CFrame.Angles(0, rad(180), 0)
	prop(model, "Portal", cf, 1.7, true)
	local surface = block(model, cf, 0, 8.7, 0.5, 10.6, 17.4, 0.3, rgb(18, 66, 200), Material.Neon)
	surface.Name = "PlayPortal"
	surface.Transparency = 0.25
	surface.CanQuery = true
	-- the prompt hangs at eye height in front of the arch, in reach from the steps
	local spot = Instance.new("Attachment")
	spot.Name = "PromptSpot"
	spot.Position = Vector3.new(0, -3.5, -5)
	spot.Parent = surface
	light(surface, CRYSTAL, 32, 1.5)
	emitter(surface, {
		Texture = "rbxasset://textures/particles/forcefield_vortex_main.dds",
		Color = ColorSequence.new(rgb(170, 230, 255), rgb(60, 120, 255)),
		LightEmission = 1,
		Brightness = 3,
		Size = NumberSequence.new(3, 9.5),
		Transparency = fade(0.35),
		Lifetime = NumberRange.new(2.4),
		Rate = 3.5,
		Speed = NumberRange.new(0.05),
		EmissionDirection = Enum.NormalId.Front,
		Shape = Enum.ParticleEmitterShape.Sphere,
		RotSpeed = NumberRange.new(70, 110),
		Rotation = NumberRange.new(0, 360),
		ZOffset = 0.5,
	})
	for _, side in { -1, 1 } do
		prop(model, "Statue", facing(side * 21, STAGE, PORTAL_Z - 1, side * 8, SPAWN.Z), 1.5, true)
	end
	plaque(model, cf * CFrame.new(0, 20.6, -3.6), 9, 4, "Play")
end

local function altar(model)
	local cf = facing(-35, 0, CROSS_Z, SPAWN.X, SPAWN.Z)
	prop(model, "SummonAltar", cf, 1.25, true)
	local shrine = ghost(model, "SummonShrine", Vector3.new(4, 4, 4), cf * CFrame.new(0, 5.5, 0))
	shrine.CanQuery = true
	light(shrine, CRYSTAL, 24, 1.3)
	emitter(shrine, {
		Texture = "rbxasset://textures/particles/forcefield_glow_main.dds",
		Color = ColorSequence.new(rgb(190, 236, 255), CRYSTAL),
		LightEmission = 1,
		Size = NumberSequence.new(0.9, 0.1),
		Transparency = fade(0.2),
		Lifetime = NumberRange.new(1.6, 2.6),
		Rate = 9,
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top,
	})
	local shards = motion(model, shrine.CFrame, 0.7, 0.5, Vector3.yAxis)
	-- the crystal of the crystal prop, without its altar
	if Models.has("prop/Crystal") then
		local source = Models.clone("prop/Crystal")
		local gem = source:FindFirstChild("crystal")
		for i = 0, if gem then 3 else -1 do
			local shard = gem:Clone()
			local turn = shrine.CFrame * CFrame.Angles(0, rad(i * 120), 0)
			shard.Size *= if i == 0 then 1.1 else 0.45
			shard.CFrame = if i == 0
				then turn
				else turn * CFrame.new(0, -0.6, 4) * CFrame.Angles(rad(14), 0, 0)
			shard.CastShadow = false
			shard.Parent = shards
		end
		source:Destroy()
	end
	signpost(model, -1, "Summon")
end

local function shop(model)
	local cf = facing(35, 0, CROSS_Z, SPAWN.X, SPAWN.Z)
	prop(model, "Merchant", cf, 1.45, true)
	local stall = ghost(model, "ShopStall", Vector3.new(8, 5, 4), cf * CFrame.new(0, 4, -4))
	stall.CanQuery = true
	light(stall, GOLD, 22, 1)
	prop(model, "Chest", cf * CFrame.new(-9.5, 0, -5) * CFrame.Angles(0, rad(-24), 0), 1)
	signpost(model, 1, "Shop")
end

local function board(model)
	local cf = facing(35, 0, -27, SPAWN.X, SPAWN.Z)
	local face = block(model, cf, 0, 8.5, 0, 15, 10, 0.8, rgb(18, 19, 28))
	face.Name = "EndlessBoard"
	face.CanQuery = true
	block(model, cf, 0, 8.5, 0.3, 16.2, 11.2, 0.8, OLD_GOLD, Material.Metal)
	block(model, cf, 0, 8, 1, 17.4, 16, 1.4, DARK, Material.Cobblestone)
	for _, side in { -1, 1 } do
		prop(model, "Trophy", cf * CFrame.new(side * 11.5, 0, -0.5), 1.6)
	end
	plaque(model, cf * CFrame.new(0, 16.4, -0.2), 11, 2.8, "Endless")
	local glow = ghost(model, "BoardLight", Vector3.one, cf * CFrame.new(0, 6, -6))
	light(glow, FIRE, 18, 0.8)
end

-- the gap between the last two is the way to the altar and the shop
local ROWS = { -21.4, -11.7, -2, 13 }

local function champions(model)
	local folder = Instance.new("Folder")
	folder.Name = "HeroPedestals"
	folder.Parent = model
	for i, heroId in Heroes.ORDER do
		-- two rows, the last heroes of the order (the rarest) closest to the spawn
		local side = if i % 2 == 0 then 1 else -1
		local z = ROWS[math.floor((i - 1) / 2) + 1]
		local base = facing(side * 17.5, 0, z, 0, z + 18)
		block(folder, base, 0, 0.5, 0, 8.4, 1, 8.4, DARK)
		block(folder, base, 0, 1.1, 0, 7.4, 0.24, 7.4, OLD_GOLD, Material.Metal)
		-- LobbyView puts the hero on top of this block, looking the way it looks
		local stand = block(folder, base, 0, 2, 0, 6.8, 2.4, 6.8, STONE)
		stand.Name = heroId
		stand.CastShadow = true
		stand:SetAttribute("Form", if math.floor((i - 1) / 2) % 2 == 1 then 4 else 3)
		write(stand, Heroes.defs[heroId].name, GOLD, 0.62)
	end
end

local function brazier(model, x, y, z, scale)
	local cf = CFrame.new(x, y, z)
	prop(model, "Brazier", cf, scale)
	local coals = ghost(model, "Coals", Vector3.new(1.4, 0.2, 1.4), cf * CFrame.new(0, 3.7 * scale, 0))
	light(coals, FIRE, 24, 1)
	emitter(coals, {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new(rgb(255, 196, 96), rgb(255, 72, 24)),
		LightEmission = 1,
		Brightness = 3,
		Size = NumberSequence.new(2.3 * scale, 0.3),
		Transparency = fade(0.25),
		Lifetime = NumberRange.new(0.7, 1.1),
		Rate = 13,
		Speed = NumberRange.new(3, 5),
		SpreadAngle = Vector2.new(8, 8),
		RotSpeed = NumberRange.new(-60, 60),
		Rotation = NumberRange.new(0, 360),
	})
end

local function dressing(model)
	for _, side in { -1, 1 } do
		brazier(model, side * 11, 0, 8.6, 1.4)
		brazier(model, side * 11, 0, -16.5, 1.4)
		for _, z in { -7, -17 } do
			prop(model, "Banner", facing(side * 24, 0, z, 0, z + 40), 2.5)
		end
		prop(model, "DarkPine", CFrame.new(side * 40, 0, 26), 1.3)
		prop(model, "DarkPine", CFrame.new(side * 42, 0, 38) * CFrame.Angles(0, rad(80), 0), 1.6)
	end
	prop(model, "WarTable", facing(-34, 0, -27, SPAWN.X, SPAWN.Z), 1.7, true)
	for i, z in { 40, 12, -18, -44 } do
		for _, side in { -1, 1 } do
			local cf = CFrame.new(side * (62 + i % 2 * 8), -4, z) * CFrame.Angles(0, rad(i * 70), 0)
			prop(model, "DarkPine", cf, 2 + i % 3 * 0.3)
		end
	end
end

local function horizon(model)
	-- the causeway to the citadel
	block(model, flat, 0, -1.6, -78, 18, 4, 62, STONE, Material.Cobblestone)
	for _, side in { -1, 1 } do
		block(model, flat, side * 8.6, 1, -78, 1.2, 1.6, 62, DARK, Material.Cobblestone)
		for _, z in { -58, -74, -90 } do
			prop(model, "Pillar", CFrame.new(side * 9, 0, z) * CFrame.Angles(0, rad(z * 7), 0), 1.3)
		end
	end
	-- the citadel stands free behind the portal: nothing may block the view from the spawn
	prop(model, "Citadel", CFrame.new(0, 2, -128) * CFrame.Angles(0, rad(180), 0), 1.55)
	for _, side in { -1, 1 } do
		prop(model, "Citadel", facing(side * 37, -8, -134, side * 14, 60), 0.85)
		prop(model, "Citadel", facing(side * 66, -14, -146, side * 20, 60), 0.7)
		block(model, flat, side * 52, 6, -140, 60, 24, 6, DARK, Material.Cobblestone)
		for i = 0, 5 do
			block(model, flat, side * (27 + i * 10), 19.5, -140, 5, 3, 6, DARK, Material.Cobblestone)
		end
	end
	light(ghost(model, "GateLight", Vector3.one, CFrame.new(0, 34, -92)), GOLD, 60, 1)
	-- the crag under the citadel and the mountains around the valley
	for _, crag in
		{
			{ 0, -119, -140, 24, 10 },
			{ -120, -60, -170, 26, 80 },
			{ 128, -64, -180, 28, 200 },
			{ -190, -70, -20, 30, 140 },
			{ 195, -74, -10, 30, 310 },
			{ -110, -70, 150, 26, 30 },
			{ 120, -70, 150, 26, 250 },
		}
	do
		local cf = CFrame.new(crag[1], crag[2], crag[3]) * CFrame.Angles(0, rad(crag[5]), 0)
		prop(model, "SnowRocks", cf, crag[4])
	end
	block(model, flat, 0, -30, 0, 700, 1, 700, rgb(24, 30, 40), Material.Ground)

	local mist = ghost(model, "Mist", Vector3.new(190, 1, 40), CFrame.new(0, -8, -82))
	emitter(mist, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(120, 146, 200)),
		LightInfluence = 0.4,
		Size = NumberSequence.new(26, 44),
		Transparency = fade(0.86),
		Lifetime = NumberRange.new(12, 16),
		Rate = 1.6,
		Speed = NumberRange.new(0.5, 1.2),
		RotSpeed = NumberRange.new(-6, 6),
		Rotation = NumberRange.new(0, 360),
	})
	local embers = ghost(model, "Embers", Vector3.new(70, 1, 84), CFrame.new(0, 1, 0))
	emitter(embers, {
		Texture = "rbxasset://textures/particles/forcefield_glow_main.dds",
		Color = ColorSequence.new(rgb(255, 190, 90), rgb(255, 90, 30)),
		LightEmission = 1,
		Brightness = 3,
		Size = NumberSequence.new(0.26, 0.1),
		Transparency = fade(0),
		Lifetime = NumberRange.new(5, 8),
		Rate = 18,
		Speed = NumberRange.new(1.5, 3.5),
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0.3, 0.1, 0.2),
		EmissionDirection = Enum.NormalId.Top,
	})
end

function LobbyBuilder.build()
	local model = Instance.new("Model")
	model.Name = "Lobby"

	ground(model)
	walls(model)
	portal(model)
	altar(model)
	shop(model)
	board(model)
	champions(model)
	dressing(model)
	horizon(model)

	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(SPAWN.X, 0.1, SPAWN.Z)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.Parent = model

	-- Never streamed out: the client hangs its hero statues and prompts in here, and those would not come back.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = CFrame.new()
	return model
end

return LobbyBuilder
