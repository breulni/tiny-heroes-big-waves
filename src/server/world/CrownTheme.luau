local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB
local block, drum, ball = Props.block, Props.drum, Props.ball
local NEON = Enum.Material.Neon

local Theme = {}

Theme.playerSpawn = { 71, 6 }
Theme.style = {
	ground = rgb(80, 66, 62),
	groundMaterial = Enum.Material.Slate,
	path = rgb(218, 188, 150),
	worn = rgb(204, 172, 136),
	print = rgb(160, 132, 110),
	shoulder = rgb(52, 44, 46),
	shoulderMaterial = Enum.Material.Basalt,
	kerb = rgb(136, 126, 124),
	kerbAlt = rgb(108, 100, 102),
	kerbMaterial = Enum.Material.Basalt,
	slotApron = rgb(34, 28, 32),
	pathMaterial = Enum.Material.Sand,
	pathEdge = rgb(40, 32, 34),
	pathEdgeMaterial = Enum.Material.SmoothPlastic,
	padRim = rgb(30, 28, 36),
	padRimMaterial = Enum.Material.SmoothPlastic,
	padTop = rgb(214, 222, 236),
	stone = rgb(120, 112, 122),
	gateStone = rgb(150, 134, 132),
	gateMaterial = Enum.Material.Basalt,
	gateTrim = rgb(236, 226, 200),
	gateGlow = rgb(255, 122, 30),
}

local LAVA = rgb(255, 92, 12)
local HOT = rgb(255, 156, 30)
local BASALT = rgb(84, 72, 74)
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
			BASALT:Lerp(rgb(112, 80, 74), i / 8),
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
			if i == 2 then rgb(96, 84, 112) else rgb(48, 42, 60),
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

	-- lava stays at the edges as an accent: monsters and heroes are the warm colours on this map
	river(parent, { { -18, -86 }, { -30, -68 }, { -66, -62 }, { -96, -38 }, { -100, 20 } }, 4.5)
	river(parent, { { -18, -86 }, { 2, -66 }, { 42, -62 }, { 82, -48 }, { 92, -8 }, { 110, 30 } }, 4.5)

	-- keep the view on the spawn gate open
	layout:reserve(-69, -8, 10)
	layout:reserve(-69, 8, 9)

	Scatter.patches(ctx, rgb(62, 53, 55), Enum.Material.Slate, {
		{ -20, -100, 90 },
	})

	for _, p in { { -67, 40, 7 }, { 68, 38, 8 } } do
		Scatter.landmark(ctx, p[1], p[2], p[3] / 2 + 1.5, 0, function(x, z)
			pool(parent, x, z, p[3])
			stoneRing(parent, x, z, p[3])
		end)
	end

	for _, arch in { { 88, -26, 65, 1.3 }, { -90, 44, 40, 1.4 } } do
		Scatter.landmark(ctx, arch[1], arch[2], 5.8 * arch[4], 7.5 * arch[4], function(x, z)
			boneArch(parent, Props.at(x, z, arch[3]), arch[4])
		end)
	end
	for _, s in { { -56, 44, 30 }, { 56, 44, -35 } } do
		Scatter.landmark(ctx, s[1], s[2], 2.2, 3.5, function(x, z)
			skull(parent, Props.at(x, z, s[3]))
		end)
	end

	local rng = Random.new(9)
	for _, c in { { -92, -12 }, { 96, 26 }, { -96, 52 }, { 70, -52 }, { -52, -54 } } do
		cracks(ctx.ground, c[1], c[2], rng:NextNumber(5, 7), rng)
	end
	for i, o in { { -92, -22 }, { 90, -34 }, { -88, 22 }, { 90, 46 }, { -36, -54 }, { 30, -54 } } do
		Scatter.landmark(ctx, o[1], o[2], 2.6, 5.4, function(x, z)
			obsidian(parent, Props.at(x, z, i * 40), 0.9 + i % 3 * 0.2)
		end)
	end
	for _, v in { { -66, -50 }, { 62, -48 } } do
		Scatter.landmark(ctx, v[1], v[2], 2.4, 2.4, function(x, z)
			vent(parent, Props.at(x, z))
		end)
	end
	-- bubbles of lava rising in the moat
	for i, b in { { -30, -68 }, { -66, -62 }, { -98, -10 }, { 42, -62 }, { 92, -8 } } do
		local bubble = Props.motion(parent, "bob", 1.4 + i * 0.2, 0.6)
		bubble.PrimaryPart = lava(ball(bubble, CFrame.identity, b[1], 0, b[2], 2.4, HOT, NEON))
		lava(ball(bubble, CFrame.identity, b[1] + 1.6, -0.3, b[2] + 1, 1.3, HOT, NEON))
	end
	-- cliffs step up at the sides
	for i, t in { { -126, -14, 34, 6 }, { -124, 42, 30, 3 }, { 130, -28, 34, 7 }, { 126, 30, 30, 3.5 } } do
		Scatter.terrace(
			ctx,
			t[1],
			t[2],
			t[3],
			t[4],
			rgb(80, 68, 68),
			rgb(52, 44, 50),
			Enum.Material.Slate,
			function(y)
				deadTree(parent, Props.at(t[1] - 4, t[2] + 3, i * 70, y), 1.3)
				obsidian(parent, Props.at(t[1] + 6, t[2] - 2, i * 30, y), 1.6)
			end
		)
	end
	Scatter.tufts(ctx, { -76, 76, -47, 47 }, 14, rgb(112, 96, 86))
	Scatter.tufts(ctx, { -100, 100, -55, 68 }, 20, rgb(46, 36, 38))
	Props.weather(parent, 4, Enum.NormalId.Top, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 180, 60), rgb(255, 80, 30)),
		Size = NumberSequence.new(0.5, 0),
		LightEmission = 1,
		Lifetime = NumberRange.new(3, 5),
		Rate = 4,
		Speed = NumberRange.new(2, 4),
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
	-- quiet, ground coloured detail so the middle is not one bare sheet
	Scatter.run(ctx, { -76, 76, -47, 47 }, {
		count = 18,
		radius = 1.4,
		gap = 5,
		make = function(x, z, rng)
			local yaw, size = rng:NextInteger(0, 359), rng:NextNumber(0.5, 1)
			Props.rock(parent, Props.at(x, z, yaw), rgb(104, 88, 86), size, Enum.Material.Basalt)
		end,
	})
	for _, t in { { -72, -46 }, { -40, -50 }, { 60, -40 }, { 74, -36 } } do
		Scatter.landmark(ctx, t[1], t[2], 2.6, 9, function(x, z)
			deadTree(parent, Props.at(x, z, t[1] * 3), 1.2)
		end)
	end

	trees({ -120, -84, -55, 65 }, 9)
	trees({ 84, 120, -40, 65 }, 9)

	-- basalt columns and boulders frame the playfield from outside it
	local function columns(x, z, rng)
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
				BASALT:Lerp(rgb(130, 124, 140), rng:NextNumber(0, 0.35))
			)
		end
	end
	local function boulder(x, z, rng)
		Props.rock(
			parent,
			Props.at(x, z, rng:NextInteger(0, 359)),
			BASALT,
			rng:NextNumber(0.8, 1.6),
			Enum.Material.Basalt
		)
	end
	for _, area in { { -110, -82, -58, 70 }, { 82, 110, -58, 70 }, { -80, 80, 52, 72 } } do
		Scatter.run(ctx, area, { count = 4, radius = 3, height = 5, gap = 3, make = columns })
		Scatter.run(ctx, area, { count = 6, radius = 1.6, gap = 2, make = boulder })
	end
end

return Theme
