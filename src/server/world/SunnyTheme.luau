-- Duskfall Village: a burned village at sunset. The road is the brightest ground; the houses, the watchtower and the
-- windmill stand behind it, the graveyard on the left.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)
local Scatter = require(script.Parent.Scatter)

local rgb = Color3.fromRGB

local Theme = {}

Theme.playerSpawn = { 72, 24 }
Theme.style = {
	ground = rgb(66, 62, 46),
	groundMaterial = Enum.Material.LeafyGrass,
	path = rgb(176, 150, 122),
	pathMaterial = Enum.Material.Cobblestone,
	pathEdge = rgb(84, 66, 50),
	pathEdgeMaterial = Enum.Material.Ground,
	padRim = rgb(74, 74, 84),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(208, 190, 160),
	slotApron = rgb(38, 36, 30),
	shoulder = rgb(56, 48, 38),
	shoulderMaterial = Enum.Material.Mud,
	worn = rgb(196, 168, 136),
	print = rgb(128, 102, 78),
	kerb = rgb(120, 112, 104),
	kerbAlt = rgb(94, 88, 84),
	kerbMaterial = Enum.Material.Slate,
	stone = rgb(92, 92, 104),
	gateStone = rgb(66, 60, 66),
	gateMaterial = Enum.Material.Cobblestone,
	gateTrim = rgb(46, 32, 34),
	gateGlow = rgb(255, 98, 40),
}

-- { key, x, z, yaw (0 faces the camera), scale }
Theme.props = {
	-- the street: every house shows another side
	{ "House1", -67, -53, 18, 1.05 },
	{ "House2", -40, -54, -10, 1.1 },
	{ "House1", -12, -57, -35, 1.1 },
	{ "House1", 24, -53, 12, 1.16 },
	{ "House2", 50, -54, 35, 1 },
	{ "Windmill", 82, -38, -24, 1.32 },
	{ "Tower", 81, -5, -20, 1.7 },

	-- between the street and the road
	{ "Cart", -12, -41, 24, 1.25 },
	{ "DeadTree", 4, -45, 60, 0.95 },
	{ "Fence", -24, -46, 4, 1.35 },
	{ "Fence", 38, -43, -6, 1.35 },
	{ "Rocks", 62, -40, 30, 1.2 },
	{ "Fence", 66, -31, 60, 1.35 },
	{ "DarkOak", 64, -21, 130, 0.9 },
	{ "Banner", 76, 8, 20, 1.75 },
	{ "Banner", 77, 32, -20, 1.75 },

	-- the woods the monsters come from
	{ "DeadTree", -84, -42, 0, 1.2 },
	{ "Rocks", -88, -31, 80, 1.95 },
	{ "DarkPine", -96, -38, 0, 1.68 },
	{ "DarkPine", -92, -18, 50, 1.54 },
	{ "Rocks", -84, -11, 200, 1.5 },
	{ "DarkPine", -101, -26, 110, 1.89 },
	{ "DarkPine", -99, -8, 20, 1.4 },

	-- graveyard around the stone knight
	{ "Statue", -69, 15, 25, 1.05 },
	{ "Graves", -58, 9, -10, 1.45 },
	{ "Graves", -57, 21, 15, 1.52 },
	{ "Graves", -68, 29, -20, 1.38 },
	{ "Graves", -82, 24, 30, 1.45 },
	{ "Graves", -80, 8, 10, 1.3 },
	{ "DeadTree", -60, -3, 40, 0.95 },
	{ "DeadTree", -88, 14, 170, 1.15 },
	{ "DeadTree", -54, 37, 250, 1 },
	{ "Fence", -45, 32, 72, 1.28 },
	{ "Fence", -66, 41, 5, 1.35 },
	{ "Fence", -76, 40, -8, 1.35 },

	-- low things in front, taller ones only in the corners
	{ "Cart", -28, 43, 200, 1.25 },
	{ "Rocks", -16, 45, 20, 1.05 },
	{ "Fence", 0, 43, -5, 1.35 },
	{ "Fence", 10, 44, 8, 1.35 },
	{ "DarkOak", 24, 44, 10, 0.9 },
	{ "Rocks", 34, 40, 140, 1.2 },
	{ "Cart", 70, 42, -40, 1.25 },
	{ "DarkOak", -84, 48, 80, 1.2 },
	{ "DarkPine", -74, 55, 0, 1.4 },
	{ "DarkOak", 86, 46, 200, 1.2 },
	{ "Rocks", 90, 26, 60, 1.65 },
	{ "DarkPine", 95, 14, 60, 1.4 },
}

Theme.backdrop = {
	{ "Rocks", -150, -120, 20, 13.5, -4 },
	{ "Rocks", -70, -165, 200, 18, -5 },
	{ "Rocks", 40, -170, 70, 19.5, -6 },
	{ "Rocks", 145, -125, 140, 15, -4 },
	{ "Rocks", -190, 0, 90, 13.5, -4 },
	{ "Rocks", 190, -10, 270, 13.5, -4 },
	{ "House2", 4, -80, 150, 1.2 },
	{ "House1", 74, -82, 200, 1.26 },
	{ "House1", -98, -78, 100, 1.16 },
}

local FIRELIGHT = rgb(255, 138, 52)

local function burningHouse(ctx, x, z)
	local parent = ctx.parent
	Dressing.stain(ctx, x, z + 4, 40, 30, rgb(14, 11, 10), 0.1)
	Dressing.stain(ctx, x + 2, z + 11, 32, 20, rgb(255, 110, 36), 0.35)
	Dressing.fire(parent, Props.at(x - 2, z + 1, 0, 6), 6, 12)
	Dressing.smoke(parent, Props.at(x, z - 2, 0, 11), 6, rgb(44, 36, 38), 2.2)
	Dressing.light(parent, Props.at(x, z + 7, 0, 8), rgb(255, 104, 34), 46, 3.2)
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	Dressing.props(ctx, Theme.props)
	Dressing.backdrop(ctx, Theme.backdrop)
	burningHouse(ctx, -40, -54)

	-- windows that still burn, and the watch on the tower
	for _, w in { { -65, -43 }, { 25, -42 } } do
		Dressing.light(parent, Props.at(w[1], w[2], 0, 5), FIRELIGHT, 26, 1.9)
		Dressing.stain(ctx, w[1], w[2], 26, 16, FIRELIGHT, 0.5)
	end
	Dressing.light(parent, Props.at(76, -22, 0, 12), FIRELIGHT, 34, 1.6)

	for _, b in { { 77, 17, 1 }, { 61, 33, 1 }, { -49, -46, 0.9 }, { -72, 4, 0.8 } } do
		local bowl = Dressing.brazier(ctx, b[1], b[2], b[3])
		if bowl and b[3] == 1 then
			Dressing.fire(parent, bowl, 2.4, 9)
			Dressing.light(parent, bowl + Vector3.new(0, 2, 0), FIRELIGHT, 24, 1.8)
		end
	end

	Dressing.crows(parent, Props.at(80, -40, 0, 33), 13, 5, 0.32)
	Dressing.crows(parent, Props.at(-68, 10, 0, 22), 10, 4, -0.26)

	-- mud, moss and old blood break up the ground
	local mud, moss, ash = rgb(38, 29, 22), rgb(54, 66, 36), rgb(24, 22, 24)
	for i, s in
		{
			{ -68, 18, 58, 44, ash },
			{ -14, -42, 50, 20, mud },
			{ 40, -46, 64, 22, mud },
			{ 74, -18, 40, 60, mud },
			{ -14, 0, 26, 60, moss },
			{ 22, 0, 24, 52, moss },
			{ 60, -34, 40, 34, moss },
			{ 10, 40, 80, 26, mud },
			{ -52, 0, 32, 44, moss },
			{ 78, 40, 50, 40, ash },
			{ -94, -26, 50, 60, ash },
			{ -50, 52, 70, 30, moss },
			{ 0, -84, 190, 50, ash },
			{ 0, 74, 200, 40, ash },
		}
	do
		Dressing.stain(ctx, s[1], s[2], s[3], s[4], s[5], 0.15, i * 47 % 30 - 15)
	end

	-- a dark forest closes the back and the sides
	local function wood(area, count, keys, low, high)
		Scatter.run(ctx, area, {
			count = count,
			radius = 3,
			height = 15,
			gap = 0.5,
			make = function(x, z, rng)
				local key = keys[rng:NextInteger(1, #keys)]
				local at = { key, x, z, rng:NextInteger(0, 359), rng:NextNumber(low, high) }
				Dressing.backdrop(ctx, { at })
			end,
		})
	end
	wood({ -125, 125, -84, -68 }, 20, { "DarkPine", "DarkPine", "DeadTree" }, 1.3, 2)
	wood({ -135, -100, -64, 60 }, 10, { "DarkPine", "DarkOak" }, 1, 1.4)
	wood({ 100, 135, -64, 60 }, 10, { "DarkPine", "DarkOak" }, 1, 1.4)

	-- rubble along the road
	Scatter.run(ctx, { -76, 76, -44, 46 }, {
		count = 16,
		radius = 1.5,
		height = 1.5,
		gap = 5,
		make = function(x, z, rng)
			local at = { "Rocks", x, z, rng:NextInteger(0, 359), rng:NextNumber(0.35, 0.55) }
			Dressing.backdrop(ctx, { at })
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
