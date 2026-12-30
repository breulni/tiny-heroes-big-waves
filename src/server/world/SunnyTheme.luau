-- Duskfall Village: a burned village at sunset. The road is the brightest ground; the houses, the watchtower and the
-- windmill stand behind it, the graveyard on the left.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB

local Theme = {}

Theme.playerSpawn = { 72, 24 }
Theme.style = {
	ground = rgb(168, 164, 112),
	groundMaterial = Enum.Material.LeafyGrass,
	path = rgb(206, 182, 152),
	pathMaterial = Enum.Material.Cobblestone,
	pathEdge = rgb(104, 84, 64),
	pathEdgeMaterial = Enum.Material.Ground,
	padRim = rgb(74, 74, 84),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(206, 180, 140),
	slotApron = rgb(62, 56, 46),
	shoulder = rgb(92, 78, 60),
	shoulderMaterial = Enum.Material.Mud,
	worn = rgb(214, 192, 162),
	print = rgb(166, 140, 112),
	kerb = rgb(146, 138, 130),
	kerbAlt = rgb(116, 110, 106),
	kerbMaterial = Enum.Material.Slate,
	stone = rgb(92, 92, 104),
	gateStone = rgb(66, 60, 66),
	gateMaterial = Enum.Material.Cobblestone,
	gateTrim = rgb(46, 32, 34),
	gateGlow = rgb(255, 98, 40),
}

-- { key, x, z, yaw (0 faces the camera), scale, y }
Theme.props = {
	-- the street: every house shows another side
	{ "House1", -67, -53, 18, 1.05 },
	{ "House2", -40, -54, -10, 1.1 },
	{ "House1", -13, -57, -35, 1.1 },
	{ "House1", 24, -53, 12, 1.15 },
	{ "House2", 50, -54, 35, 1 },
	{ "Windmill", 82, -38, -24, 1.32 },
	{ "Tower", 81, -5, -20, 1.7 },

	-- between the street and the road
	{ "Cart", -11, -42, 24, 1.25 },
	{ "BurntTree", 4, -45, 60, 1.1 },
	{ "Fence", -27, -44, 4, 1.35 },
	{ "Fence", -22, -44.5, -5, 1.35 },
	{ "Fence", 37, -43, -6, 1.35 },
	{ "Fence", 42, -42.5, 3, 1.35 },
	{ "BurntTree", 63, -38, 30, 1.1 },
	{ "Fence", 66, -29, 60, 1.35 },
	{ "BurntTree", 65, -20, 130, 1 },
	{ "Banner", 76, 8, 20, 1.75, -1.4 },
	{ "Banner", 77, 32, -20, 1.75, -1.4 },

	-- the woods the monsters come from
	{ "DeadTree", -84, -42, 0, 1.2 },
	{ "DarkPine", -96, -38, 0, 1.7 },
	{ "DarkPine", -90, -16, 50, 1.5 },
	{ "DarkPine", -101, -26, 110, 1.9 },
	{ "DarkPine", -99, -8, 20, 1.4 },
	{ "BurntTree", -83, -9, 200, 1.1 },

	-- graveyard around the stone knight; the graves sink so their bright turf stays under the ground
	{ "Statue", -69, 15, 25, 1.05 },
	{ "Graves", -58, 9, -10, 1.45, -0.9 },
	{ "Graves", -57, 21, 15, 1.5, -0.9 },
	{ "Graves", -68, 29, -20, 1.4, -0.9 },
	{ "Graves", -82, 24, 30, 1.45, -0.9 },
	{ "Graves", -80, 8, 10, 1.3, -0.8 },
	{ "BurntTree", -61, -3, 40, 1.15 },
	{ "BurntTree", -88, 14, 170, 1.4 },
	{ "BurntTree", -54, 37, 250, 1.2 },
	{ "Fence", -46, 30, 72, 1.35 },
	{ "Fence", -47.5, 25, 74, 1.35 },
	{ "Fence", -62, 41, 5, 1.35 },
	{ "Fence", -67, 41.5, 2, 1.35 },
	{ "Fence", -77, 40, -8, 1.35 },

	-- low things in front, taller ones only in the corners
	{ "Cart", -28, 43, 200, 1.25 },
	{ "RuinArch", 24, 43, 10, 0.8 },
	{ "Fence", 0, 43, -5, 1.35 },
	{ "Fence", 5, 43.3, 3, 1.35 },
	{ "Cart", 70, 42, -40, 1.25 },
	{ "DarkPine", -85, 48, 80, 1.7 },
	{ "DarkPine", -74, 55, 0, 1.4 },
	{ "BurntTree", 88, 46, 200, 1.2 },
	{ "DarkPine", 95, 14, 60, 1.4 },
	{ "House2", -34, 72, 190, 1.1 },
	{ "House1", 44, 70, 170, 1.1 },
}

-- burned down to the lowest courses: { x, z, yaw, length }
Theme.walls = {
	{ -23, -53, 70, 9 },
	{ 5, -53, -12, 11 },
	{ 37, -51, 80, 9 },
	{ 57, -40, -20, 8 },
	{ -14, 45, 14, 10 },
	{ 34, 43, -24, 9 },
}

Theme.backdrop = {
	{ "House2", 4, -82, 150, 1.2 },
	{ "House1", 74, -84, 200, 1.2 },
	{ "House1", -98, -78, 100, 1.1 },
	{ "CastleRuin", -34, -205, 170, 3.4 },
}

local FIRELIGHT = rgb(255, 150, 70)
-- above 1 on purpose: a decal this bright looks lit
local POOL = Color3.fromRGB(560, 230, 80)

local function burningHouse(ctx, x, z)
	local parent = ctx.parent
	Dressing.stain(ctx, x, z + 4, 44, 34, rgb(20, 15, 13))
	Dressing.stain(ctx, x + 2, z + 8, 30, 16, POOL, 0.6)
	Dressing.fire(parent, Props.at(x - 2, z + 1, 0, 6), 6, 12)
	Dressing.smoke(parent, Props.at(x, z - 2, 0, 11), 6, rgb(60, 50, 52), 2.2)
	Dressing.light(parent, Props.at(x, z + 3, 0, 7), rgb(255, 110, 40), 20, 1.2)
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	Dressing.props(ctx, Theme.props)
	Dressing.backdrop(ctx, Theme.backdrop)
	burningHouse(ctx, -40, -54)
	-- dark on their own, because weak phones draw them without haze
	Dressing.ridges(ctx, { rgb(42, 32, 48), rgb(66, 44, 58) })
	Props.skyline(parent, rgb(212, 112, 82), rgb(112, 66, 92), 330)

	for _, w in Theme.walls do
		Dressing.wall(ctx, w[1], w[2], w[3], w[4], rgb(118, 108, 104))
	end

	-- windows that still burn, and the watch on the tower
	for _, w in { { -65, -44 }, { 25, -43 } } do
		Dressing.light(parent, Props.at(w[1], w[2], 0, 5), FIRELIGHT, 13, 1.4)
		Dressing.stain(ctx, w[1], w[2], 20, 12, POOL, 0.72)
	end

	for _, b in { { 77, 17, 1 }, { 61, 33, 1 }, { -49, -46, 0.9 }, { -72, 4, 0.8 } } do
		local bowl = Dressing.brazier(ctx, b[1], b[2], b[3])
		if bowl and b[3] == 1 then
			Dressing.fire(parent, bowl, 2.4, 9)
			Dressing.light(parent, bowl + Vector3.new(0, 2, 0), FIRELIGHT, 13, 1.3)
		end
	end

	Dressing.crows(parent, Props.at(80, -40, 0, 33), 13, 5, 0.32)
	Dressing.crows(parent, Props.at(-68, 10, 0, 22), 10, 4, -0.26)

	-- trampled earth in the street and at the camp, older grass inside the bends of the road
	local moss, dark = rgb(120, 146, 66), rgb(62, 42, 28)
	for i, s in
		{
			{ -14, -2, 30, 50, moss },
			{ 22, 4, 26, 44, moss },
			{ -50, -2, 34, 44, moss },
			{ 60, -34, 40, 34, moss },
			{ -50, 52, 70, 30, moss },
			{ 40, 48, 60, 30, moss },
			{ -69, 16, 50, 44, dark },
			{ -90, -28, 50, 50, dark },
			{ 82, -10, 40, 40, dark },
			{ 20, -48, 80, 26, dark },
			{ -50, -46, 80, 26, dark },
			{ 76, 28, 50, 60, dark },
			{ 24, 34, 50, 26, dark },
			{ -20, 44, 50, 22, dark },
		}
	do
		Dressing.stain(ctx, s[1], s[2], s[3], s[4], s[5], if s[5] == dark then 0.3 else 0.1, i * 47 % 30 - 15)
	end

	-- a dark forest closes every side
	local function wood(area, count, keys, low, high)
		Scatter.run(ctx, area, {
			count = count,
			radius = 3,
			height = 15,
			gap = 1,
			make = function(x, z, rng)
				local key = keys[rng:NextInteger(1, #keys)]
				local at = { key, x, z, rng:NextInteger(0, 359), rng:NextNumber(low, high) }
				Dressing.backdrop(ctx, { at })
			end,
		})
	end
	local pines, mixed = { "DarkPine", "DarkPine", "BurntTree" }, { "DarkPine", "BurntTree" }
	wood({ -130, 130, -96, -68 }, 28, pines, 1.8, 2.8)
	wood({ -130, -102, -66, 80 }, 22, mixed, 1.8, 2.7)
	wood({ 104, 132, -66, 80 }, 22, mixed, 1.8, 2.7)
	wood({ -112, 112, 74, 104 }, 40, pines, 1.8, 2.6)

	-- rubble along the road
	Scatter.run(ctx, { -76, 76, -44, 46 }, {
		count = 9,
		radius = 1.2,
		height = 1.5,
		gap = 5,
		make = function(x, z, rng)
			Dressing.crag(ctx, x, z, rng:NextNumber(0.9, 1.6), rgb(120, 112, 106), Enum.Material.Rock)
		end,
	})

	Props.weather(parent, 3, Enum.NormalId.Top, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 176, 70), rgb(255, 70, 24)),
		Size = NumberSequence.new(0.55, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(4, 7),
		Rate = 9,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(1, 0.4, 0),
	})
end

return Theme
