local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball
local NEON = Enum.Material.Neon

local Theme = {}

Theme.playerSpawn = { 71, 6 }
Theme.style = {
	ground = rgb(108, 70, 60),
	groundMaterial = Enum.Material.Slate,
	path = rgb(240, 192, 130),
	worn = rgb(224, 170, 112),
	print = rgb(178, 124, 90),
	shoulder = rgb(70, 46, 52),
	shoulderMaterial = Enum.Material.Basalt,
	kerb = rgb(64, 48, 62),
	kerbAlt = rgb(96, 70, 76),
	kerbMaterial = Enum.Material.Basalt,
	slotApron = rgb(56, 36, 42),
	pathMaterial = Enum.Material.Sand,
	pathEdge = rgb(62, 40, 44),
	pathEdgeMaterial = Enum.Material.SmoothPlastic,
	padRim = rgb(48, 40, 56),
	padRimMaterial = Enum.Material.SmoothPlastic,
	padTop = rgb(188, 196, 214),
	stone = rgb(96, 84, 100),
	gateStone = rgb(70, 54, 66),
	gateMaterial = Enum.Material.Basalt,
	gateTrim = rgb(236, 226, 200),
	gateGlow = rgb(255, 90, 40),
}

local LAVA = rgb(255, 92, 12)
local HOT = rgb(255, 156, 30)
local BASALT = rgb(86, 62, 62)
local BONE = rgb(240, 230, 204)
local CHAR = rgb(54, 40, 40)

local function glow(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = parent
end

local function lava(part)
	part.CastShadow = false
	return part
end

local function volcano(parent, cf)
	local tiers = { { 92, 10 }, { 76, 9 }, { 61, 9 }, { 47, 8 }, { 35, 8 }, { 26, 6 } }
	local y = 0
	for i, tier in tiers do
		drum(
			parent,
			cf,
			0,
			y + tier[2] / 2,
			0,
			tier[1],
			tier[2],
			BASALT:Lerp(rgb(130, 74, 66), i / 8),
			Enum.Material.Slate
		)
		y += tier[2]
	end
	local crater = lava(drum(parent, cf, 0, y + 0.2, 0, 20, 0.8, LAVA, NEON))
	glow(crater, LAVA, 60, 3)
	ball(parent, cf, 0, y, 0, 10, HOT, NEON)
	-- lava running down the front
	local radius, height = 46, 0
	for i, tier in tiers do
		radius = tier[1] / 2
		lava(
			block(
				parent,
				cf,
				(i % 2) * 2 - 1,
				height + tier[2] / 2,
				radius + 0.2,
				7 - i * 0.6,
				tier[2] + 0.2,
				0.8,
				LAVA,
				NEON
			)
		)
		local nextRadius = if tiers[i + 1] then tiers[i + 1][1] / 2 else 10
		lava(
			block(
				parent,
				cf,
				(i % 2) * 2 - 1,
				height + tier[2] + 0.15,
				(radius + nextRadius) / 2,
				7 - i * 0.6,
				0.4,
				radius - nextRadius + 1,
				LAVA,
				NEON
			)
		)
		height += tier[2]
	end
	for i, puff in { { 0, 6, 12 }, { 3, 12, 15 }, { -2, 17, 12 }, { 8, 21, 17 } } do
		local smoke = ball(parent, cf, puff[1], y + puff[2], -i * 2, puff[3], rgb(128, 112, 126))
		smoke.Transparency = 0.05 + i * 0.09
		smoke.CastShadow = false
		if i == 1 then
			local emitter = Instance.new("ParticleEmitter")
			emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
			emitter.Color = ColorSequence.new(rgb(150, 134, 150))
			emitter.Size = NumberSequence.new(7, 18)
			emitter.Transparency = NumberSequence.new(0.4, 1)
			emitter.Lifetime = NumberRange.new(5, 7)
			emitter.Rate = 3
			emitter.Speed = NumberRange.new(5, 8)
			emitter.SpreadAngle = Vector2.new(15, 15)
			emitter.Parent = smoke
		end
	end
end

local function deadTree(parent, cf, size)
	drum(parent, cf, 0, 2.5 * size, 0, 1.2 * size, 5 * size, CHAR, Enum.Material.Wood)
	for i, side in { -1, 1 } do
		Props.part(
			parent,
			Vector3.new(0.6, 3, 0.6) * size,
			cf
				* CFrame.new(side * 1.1 * size, (3.6 + i) * size, 0)
				* CFrame.Angles(0, 0, math.rad(-45 * side)),
			CHAR,
			Enum.Material.Wood
		)
	end
	ball(parent, cf, 0, 5.1 * size, 0, 0.6 * size, LAVA, NEON)
end

local function boneArch(parent, cf, size)
	for _, side in { -1, 1 } do
		local points = { { 4.5, 0 }, { 4.3, 3.6 }, { 2.6, 6.2 }, { 0.3, 7.2 } }
		for i = 1, 3 do
			local a = Vector3.new(side * points[i][1], points[i][2], 0) * size
			local b = Vector3.new(side * points[i + 1][1], points[i + 1][2], 0) * size
			local thickness = (1.5 - i * 0.3) * size
			Props.part(
				parent,
				Vector3.new(thickness, thickness, (b - a).Magnitude + thickness * 0.5),
				cf * CFrame.lookAt((a + b) / 2, b),
				BONE
			)
		end
		ball(parent, cf, side * 4.5 * size, 0.3, 0, 2 * size, BONE)
	end
end

local function skull(parent, cf)
	ball(parent, cf, 0, 1.6, 0, 3.6, BONE)
	block(parent, cf, 0, 0.6, 1.3, 2.2, 1.2, 1.4, BONE)
	for _, x in { -0.75, 0.75 } do
		ball(parent, cf, x, 1.8, 1.5, 0.9, rgb(40, 24, 30))
	end
end

-- glowing cracks running out from a point
local function cracks(parent, x, z, size, rng)
	local angle = rng:NextNumber(0, 6.3)
	for arm = 0, 2 do
		local from = Vector3.new(x, 0.06, z)
		local heading = angle + arm * 2.1
		for piece = 1, 2 do
			heading += rng:NextNumber(-0.7, 0.7)
			local to = from + Vector3.new(math.cos(heading), 0, math.sin(heading)) * size / piece
			local line = Props.block(
				parent,
				CFrame.lookAt((from + to) / 2, to),
				0,
				0,
				0,
				0.3 / piece + 0.12,
				0.06,
				(to - from).Magnitude + 0.2,
				if piece == 1 then LAVA else rgb(216, 60, 20),
				NEON
			)
			line.CastShadow = false
			from = to
		end
	end
end

local function obsidian(parent, cf, size)
	for i, shard in { { 0, 5.4, 6 }, { 1.5, 3.4, -20 }, { -1.3, 2.8, 24 } } do
		local height = shard[2] * size
		Props.part(
			parent,
			Vector3.new(1.4 * size, height, 1.4 * size),
			cf
				* CFrame.new(shard[1] * size, height * 0.4, 0)
				* CFrame.Angles(0, math.rad(45 * i), math.rad(shard[3])),
			if i == 2 then rgb(132, 84, 168) else rgb(64, 40, 92),
			Enum.Material.Glass
		)
	end
end

local function vent(parent, cf)
	drum(parent, cf, 0, 0.6, 0, 4.4, 1.2, rgb(150, 126, 70), Enum.Material.Slate)
	drum(parent, cf, 0, 1.4, 0, 3, 0.8, rgb(206, 176, 72), Enum.Material.Slate)
	local mouth = drum(parent, cf, 0, 1.85, 0, 1.8, 0.2, HOT, NEON)
	mouth.CastShadow = false
	-- smoke leaves along the part's up axis, so it needs one that stands upright
	local puff = Props.block(parent, cf, 0, 2.1, 0, 0.8, 0.2, 0.8, HOT, NEON)
	puff.Transparency = 1
	Props.smoke(puff, rgb(214, 190, 180), 1.4, 1.4)
end

-- a fallen temple: stumps of columns and one that still stands
local function ruin(parent, cf)
	local stone, dark = rgb(196, 160, 134), rgb(150, 116, 108)
	block(parent, cf, 0, 0.3, 0, 11, 0.6, 6, dark, Enum.Material.Slate)
	for i, c in { { -4, 7 }, { 0, 3 }, { 4, 4.8 } } do
		drum(parent, cf, c[1], 0.6 + c[2] / 2, 0, 1.9, c[2], stone, Enum.Material.Slate)
		block(parent, cf, c[1], 0.8 + c[2], 0, 2.5, 0.6, 2.5, dark, Enum.Material.Slate)
		if i == 2 then
			Props.part(
				parent,
				Vector3.new(4, 1.8, 1.8),
				cf * CFrame.new(1.5, 1.5, 3.6) * CFrame.Angles(0, math.rad(24), 0),
				stone,
				Enum.Material.Slate,
				Enum.PartType.Cylinder
			)
		end
	end
end

local function stoneRing(parent, x, z, diameter)
	for i = 0, 6 do
		local angle = math.rad(i * 51.4 + x)
		local radius = diameter / 2 + 1.1
		Props.rock(
			parent,
			Props.at(x + math.cos(angle) * radius, z + math.sin(angle) * radius, i * 47),
			if i % 2 == 0 then rgb(70, 48, 56) else rgb(120, 86, 80),
			0.55 + i % 3 * 0.2,
			Enum.Material.Basalt
		)
	end
end

local function pool(parent, x, z, diameter)
	drum(parent, CFrame.identity, x, 0.03, z, diameter + 2.4, 0.1, rgb(52, 36, 44), Enum.Material.Basalt).CastShadow =
		false
	local surface = lava(drum(parent, CFrame.identity, x, 0.09, z, diameter, 0.1, LAVA, NEON))
	lava(
		drum(
			parent,
			CFrame.identity,
			x + diameter * 0.14,
			0.14,
			z - diameter * 0.08,
			diameter * 0.45,
			0.06,
			HOT,
			NEON
		)
	)
	return surface
end

local function river(parent, points, width)
	for i = 1, #points - 1 do
		local a = Vector3.new(points[i][1], 0, points[i][2])
		local b = Vector3.new(points[i + 1][1], 0, points[i + 1][2])
		local along = CFrame.lookAt((a + b) / 2, b)
		local length = (b - a).Magnitude
		Props.block(
			parent,
			along,
			0,
			0.02,
			0,
			width + 2.4,
			0.08,
			length,
			rgb(52, 36, 44),
			Enum.Material.Basalt
		).CastShadow =
			false
		lava(Props.block(parent, along, 0, 0.08 + i * 0.004, 0, width, 0.08, length, LAVA, NEON))
		drum(parent, CFrame.identity, b.X, 0.07, b.Z, width, 0.08, LAVA, NEON).CastShadow = false
	end
end

function Theme.decorate(ctx)
	local parent, layout = ctx.parent, ctx.layout
	volcano(parent, Props.at(-18, -132))

	-- lava moat behind the arena, fed by the volcano
	river(parent, { { -18, -86 }, { -30, -68 }, { -66, -62 }, { -96, -38 }, { -100, 20 } }, 7)
	river(parent, { { -18, -86 }, { 2, -66 }, { 42, -62 }, { 82, -48 }, { 92, -8 }, { 110, 30 } }, 7)

	-- warm earth, pale ash and sulfur so the ground is not one grey sheet
	Scatter.patches(ctx, rgb(132, 80, 60), Enum.Material.Ground, {
		{ -48, -44, 24 },
		{ -68, 26, 20 },
		{ 40, 36, 26 },
		{ 62, -24, 22 },
		{ -8, -40, 18 },
		{ 0, -8, 16 },
		{ 86, 44, 26 },
	})
	Scatter.patches(ctx, rgb(130, 104, 100), Enum.Material.Sand, {
		{ -74, -6, 17 },
		{ 24, -40, 19 },
		{ -40, 44, 14 },
		{ -92, 46, 22 },
		{ 100, -6, 20 },
	})
	Scatter.patches(ctx, rgb(156, 118, 60), Enum.Material.Sand, {
		{ -70, -44, 10 },
		{ 70, 30, 9 },
		{ -20, 42, 8 },
		{ 46, -36, 9 },
	})
	Scatter.patches(ctx, rgb(120, 76, 66), Enum.Material.Slate, {
		{ -62, 28, 34 },
		{ -30, 40, 22 },
		{ 46, 34, 30 },
		{ 68, -32, 28 },
		{ 0, -36, 26 },
		{ -50, -42, 20 },
		{ -98, 0, 34 },
		{ 100, -20, 30 },
		{ -20, 66, 34 },
		{ 60, 62, 26 },
		{ -20, -100, 90 },
	})

	for _, p in
		{
			{ -53, 22, 14 },
			{ -40, 40, 8 },
			{ 64, -34, 11 },
			{ 48, 33, 13 },
			{ 66, 24, 6 },
			{ 3, -30, 12 },
			{ -2, -6, 6 },
		}
	do
		if layout:isFree(p[1], p[2], p[3] / 2 + 1) then
			layout:reserve(p[1], p[2], p[3] / 2 + 1.5)
			local surface = pool(parent, p[1], p[2], p[3])
			stoneRing(parent, p[1], p[2], p[3])
			if p[3] >= 12 then
				glow(surface, LAVA, 20, 1.5)
			end
		end
	end

	for _, arch in { { -60, 4, 20, 1 }, { 32, 39, -10, 1 }, { 88, -26, 65, 1.3 }, { -90, 44, 40, 1.4 } } do
		Scatter.landmark(ctx, arch[1], arch[2], 5.8 * arch[4], 7.5 * arch[4], function(x, z)
			boneArch(parent, Props.at(x, z, arch[3]), arch[4])
		end)
	end
	for _, s in { { -67, 37, 30 }, { 68, 38, -35 }, { -40, -52, 10 } } do
		Scatter.landmark(ctx, s[1], s[2], 2.2, 3.5, function(x, z)
			skull(parent, Props.at(x, z, s[3]))
		end)
	end
	-- glowing crystal clusters
	for _, c in { { -68, -36 }, { 66, -22 }, { -44, 6 }, { 2, -44 }, { 52, -44 }, { 18, 42 }, { -72, 14 } } do
		Scatter.landmark(ctx, c[1], c[2], 2, 4, function(x, z)
			local cf = Props.at(x, z, c[1] * 5)
			for i, shard in { { 0, 4, 0 }, { 1.1, 2.6, -24 }, { -1, 2.2, 28 } } do
				Props.part(
					parent,
					Vector3.new(1, shard[2], 1),
					cf
						* CFrame.new(shard[1], shard[2] * 0.4, 0)
						* CFrame.Angles(0, math.rad(45 * i), math.rad(shard[3])),
					rgb(255, 80, 120),
					NEON
				)
			end
		end)
	end

	local rng = Random.new(9)
	for _, c in
		{
			{ -72, -40 },
			{ -58, 34 },
			{ -38, -44 },
			{ 12, -34 },
			{ 56, -30 },
			{ 74, 20 },
			{ 40, 42 },
			{ -34, 40 },
			{ -90, -12 },
			{ 94, 30 },
			{ 66, 46 },
		}
	do
		cracks(ctx.ground, c[1], c[2], rng:NextNumber(5, 8), rng)
	end
	local function scene(x, z, radius, height, make, yaw)
		Scatter.landmark(ctx, x, z, radius, height, function(px, pz)
			make(Props.at(px, pz, yaw or 0))
		end)
	end
	for i, o in { { -71, -26 }, { -48, 33 }, { 72, -44 }, { -12, -44 }, { 72, 20 }, { -92, -16 }, { 88, 46 } } do
		scene(o[1], o[2], 2.6, 5.4, function(cf)
			obsidian(parent, cf, 0.9 + i % 3 * 0.2)
		end, i * 40)
	end
	for _, v in { { -72, 30 }, { 64, -44 }, { 32, -38 } } do
		scene(v[1], v[2], 2.4, 2.4, function(cf)
			vent(parent, cf)
		end)
	end
	scene(-54, -45, 6, 7.5, function(cf)
		ruin(parent, cf)
	end, 14)
	scene(46, 43, 6, 7.5, function(cf)
		ruin(parent, cf)
	end, -168)
	-- bubbles of lava rising in the moat
	for i, b in { { -30, -68 }, { -66, -62 }, { -98, -10 }, { 42, -62 }, { 92, -8 } } do
		local bubble = Props.motion(parent, "bob", 1.4 + i * 0.2, 0.7)
		bubble.PrimaryPart = lava(ball(bubble, CFrame.identity, b[1], 0, b[2], 3, HOT, NEON))
		lava(ball(bubble, CFrame.identity, b[1] + 2, -0.3, b[2] + 1, 1.6, HOT, NEON))
	end
	-- cliffs step up at the sides
	for i, t in { { -126, -14, 34, 6 }, { -124, 42, 30, 3 }, { 130, -28, 34, 7 }, { 126, 30, 30, 3.5 } } do
		Scatter.terrace(
			ctx,
			t[1],
			t[2],
			t[3],
			t[4],
			rgb(122, 76, 66),
			rgb(70, 46, 56),
			Enum.Material.Slate,
			function(y)
				deadTree(parent, Props.at(t[1] - 4, t[2] + 3, i * 70, y), 1.3)
				obsidian(parent, Props.at(t[1] + 6, t[2] - 2, i * 30, y), 1.6)
			end
		)
	end
	Scatter.tufts(ctx, { -76, 76, -47, 47 }, 34, rgb(196, 128, 62))
	Scatter.tufts(ctx, { -100, 100, -55, 68 }, 24, rgb(58, 34, 40))
	Props.weather(parent, 4, Enum.NormalId.Top, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 180, 60), rgb(255, 80, 30)),
		Size = NumberSequence.new(0.7, 0),
		LightEmission = 1,
		Lifetime = NumberRange.new(4, 6),
		Rate = 10,
		Speed = NumberRange.new(3, 5),
		SpreadAngle = Vector2.new(35, 35),
		Drag = 0.3,
	})

	-- jagged ridges close the horizon: two crossed prisms per peak
	for _, r in
		{
			{ -150, -135, 44 },
			{ -108, -170, 62 },
			{ 62, -172, 68 },
			{ 112, -135, 48 },
			{ 168, -90, 56 },
			{ -182, -60, 52 },
		}
	do
		local cf = Props.at(r[1], r[2], 90 + r[1] % 37 - 18)
		Props.roof(parent, cf, -2, r[3] * 0.9, r[3] * 0.75, r[3], BASALT, Enum.Material.Slate)
		Props.roof(
			parent,
			cf * CFrame.new(r[3] * 0.3, 0, 6) * CFrame.Angles(0, math.rad(25), 0),
			-2,
			r[3] * 0.5,
			r[3] * 0.5,
			r[3] * 0.7,
			BASALT:Lerp(rgb(130, 90, 100), 0.3),
			Enum.Material.Slate
		)
	end

	local function trees(area, count)
		Scatter.run(ctx, area, {
			count = count,
			radius = 2.6,
			height = 9,
			gap = 1.5,
			make = function(x, z, rng)
				deadTree(parent, Props.at(x, z, rng:NextInteger(0, 359)), rng:NextNumber(1.15, 1.6))
			end,
		})
	end
	trees({ -120, -82, -55, 65 }, 10)
	trees({ 82, 120, -40, 65 }, 10)
	trees({ -74, 76, -47, 47 }, 8)

	-- basalt columns
	Scatter.run(ctx, { -110, 110, -58, 75 }, {
		count = 18,
		radius = 3,
		height = 5,
		gap = 3,
		make = function(x, z, rng)
			for i = 0, 2 do
				local h = rng:NextNumber(1.5, 4.5)
				drum(
					parent,
					Props.at(x, z),
					(i - 1) * 1.6,
					h / 2,
					(i % 2) * 1.4,
					2.2,
					h,
					BASALT:Lerp(rgb(150, 130, 150), rng:NextNumber(0, 0.35))
				)
			end
		end,
	})
	Scatter.run(ctx, { -90, 90, -55, 70 }, {
		count = 30,
		radius = 1.6,
		gap = 2,
		make = function(x, z, rng)
			Props.rock(
				parent,
				Props.at(x, z, rng:NextInteger(0, 359)),
				BASALT,
				rng:NextNumber(0.6, 1.2),
				Enum.Material.Basalt
			)
		end,
	})
	Scatter.run(ctx, { -76, 76, -47, 47 }, {
		count = 24,
		radius = 0.6,
		gap = 3,
		make = function(x, z, rng)
			ball(parent, CFrame.identity, x, 0.1, z, rng:NextNumber(0.5, 0.9), HOT, NEON)
		end,
	})
end

return Theme
