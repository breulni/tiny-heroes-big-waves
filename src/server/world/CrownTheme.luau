-- The Shattered Crown: the last courtyard of a dead king, torn loose and hanging over a violet maelstrom.
local Props = require(script.Parent.Props)

local rgb = Color3.fromRGB
local rad = math.rad
local block = Props.block
local SLATE, COBBLE = Enum.Material.Slate, Enum.Material.Cobblestone
local origin = CFrame.identity

local Theme = {}

local SOUL = rgb(150, 90, 255)
local GROUND = rgb(104, 97, 122)

Theme.playerSpawn = { 14, 34 }
Theme.style = {
	ground = GROUND,
	groundMaterial = SLATE,
	shoulder = rgb(96, 86, 100),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(116, 108, 130),
	pathEdgeMaterial = SLATE,
	path = rgb(202, 194, 212),
	pathMaterial = COBBLE,
	kerb = rgb(160, 152, 178),
	kerbAlt = rgb(120, 112, 138),
	kerbMaterial = SLATE,
	padRim = rgb(136, 130, 154),
	padRimMaterial = SLATE,
	padTop = rgb(180, 174, 196),
	stone = rgb(124, 118, 140),
	gateStone = rgb(62, 56, 78),
	gateMaterial = SLATE,
	gateGlow = rgb(170, 84, 255),
	overgrowth = rgb(88, 78, 104),
}

-- The courtyard: one slab with broken pieces along its rim, over nothing.
function Theme.buildGround(model)
	local ground = Props.solid(block(model, origin, 0, -7, -3, 176, 14, 130, GROUND, SLATE))
	ground.Name = "Ground"
	local rim = {
		{ -92, -34, 38, 50, 14 },
		{ -92, 26, 40, 60, -9 },
		{ 92, 22, 40, 60, 10 },
		{ 92, -38, 42, 50, -14 },
		{ 44, -74, 60, 24, 9 },
		{ -36, -74, 70, 26, -5 },
	}
	for i, r in rim do
		local height = 9 + i % 3 * 3
		local slab = block(
			model,
			Props.at(r[1], r[2], r[5]),
			0,
			-height / 2 - 0.02 - i % 4 * 0.02,
			0,
			r[3],
			height,
			r[4],
			GROUND:Lerp(rgb(30, 26, 44), 0.12 + i % 3 * 0.1),
			SLATE
		)
		Props.solid(slab)
	end
	-- nobody falls off the edge of the world
	for _, w in { { -112, 0, 2, 190 }, { 112, 0, 2, 190 }, { 0, -90, 226, 2 }, { 0, 70, 226, 2 } } do
		local wall = block(model, origin, w[1], 20, w[2], w[3], 60, w[4], GROUND)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CanCollide = true
		wall.CastShadow = false
	end
end

-- The storm the courtyard hangs over: two counter turning sheets far below.
local function maelstrom(parent)
	block(parent, origin, 0, -96, -40, 900, 1, 900, rgb(22, 12, 44), Enum.Material.Neon).CastShadow = false
	for i, sheet in { { -70, 520, 0.05, 0.1 }, { -44, 380, 0.08, 0.35 } } do
		local swirl = Props.motion(parent, "spin", sheet[3], 0)
		local disc = block(swirl, origin, 0, sheet[1], -30, sheet[2], 0.2, sheet[2], SOUL)
		disc.Transparency = 1
		disc.CastShadow = false
		swirl.PrimaryPart = disc
		local decal = Instance.new("Decal")
		decal.Face = Enum.NormalId.Top
		decal.Texture = "rbxasset://textures/particles/forcefield_vortex_main.dds"
		decal.Color3 = if i == 1 then rgb(120, 60, 230) else rgb(190, 130, 255)
		decal.Transparency = sheet[4]
		decal.Parent = disc
	end
end

-- Rings of royal paving around the crystal, split by the blow that broke the kingdom.
local function courtyard(ground)
	for i, ring in
		{
			{ 92, rgb(96, 90, 116), SLATE },
			{ 88, rgb(126, 100, 62), Enum.Material.Metal },
			{ 86.6, rgb(112, 105, 132), COBBLE },
			{ 50, rgb(126, 100, 62), Enum.Material.Metal },
			{ 48.6, rgb(94, 90, 120), SLATE },
		}
	do
		local y = -0.05 + i * 0.008
		Props.drum(ground, origin, 0, y, 8, ring[1], 0.1, ring[2], ring[3]).CastShadow = false
	end
	local rng = Random.new(12)
	for arm = 0, 4 do
		local heading = arm * 1.26 + 0.35
		local from = Vector3.new(math.cos(heading) * 9, 0.02, 8 + math.sin(heading) * 9)
		for piece = 1, 3 do
			local turn = heading + rng:NextNumber(-0.6, 0.6)
			local to = from + Vector3.new(math.cos(turn), 0, math.sin(turn)) * rng:NextNumber(9, 16)
			local line = CFrame.lookAt((from + to) / 2, to)
			local width = 1.15 - piece * 0.25
			local crack = block(
				ground,
				line,
				0,
				0,
				0,
				width,
				0.06,
				(to - from).Magnitude + 0.3,
				rgb(110, 50, 210),
				Enum.Material.Neon
			)
			crack.CastShadow = false
			from = to
		end
	end
end

-- What is left of the castle closes the courtyard on every side, so nobody looks at a bare edge from the ground.
local function walls(parent)
	for _, w in
		{
			{ "CastleRuin", 4, -68, 180, 1.75 },
			{ "CastleRuin", -46, -66, 190, 1.35 },
			{ "CastleRuin", 54, -64, 165, 1.3 },
			{ "BrokenTower", -76, -54, 150, 1.7 },
			{ "BrokenTower", 84, -56, 210, 1.8 },
			{ "CastleRuin", -98, -24, 100, 1.4 },
			{ "BrokenTower", -96, 8, 95, 1.7 },
			{ "CastleRuin", -96, 38, 78, 1.3 },
			{ "CastleRuin", 98, -20, 262, 1.4 },
			{ "BrokenTower", 97, 10, 265, 1.6 },
			{ "CastleRuin", 97, 40, 280, 1.3 },
			{ "BrokenTower", -80, 62, 40, 1.4 },
			{ "CastleRuin", -44, 66, 8, 1.1 },
			{ "RuinArch", -14, 64, 0, 2.4 },
			{ "CastleRuin", 18, 67, -6, 1.15 },
			{ "RuinArch", 48, 64, 4, 2.4 },
			{ "BrokenTower", 78, 62, -40, 1.4 },
		}
	do
		Props.mesh(parent, w[1], Props.at(w[2], w[3], w[4], -0.6), w[5], false)
	end
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	maelstrom(parent)
	courtyard(ctx.ground)

	-- the throne on its dais looks down on the crystal
	local throne = Props.at(68, -32, 121)
	block(parent, throne, 0, 0.5, -1, 32, 1, 30, rgb(96, 88, 116), SLATE)
	block(parent, throne, 0, 1.4, 0, 27, 1, 25, rgb(120, 112, 140), SLATE)
	Props.mesh(parent, "Throne", throne * CFrame.new(0, 1.8, 0), 1.9)
	local soul = block(parent, throne, 0, 12, -12, 1, 1, 1, SOUL)
	soul.Transparency = 1
	Props.glow(soul, SOUL, 40, 2)

	Props.meshes(parent, {
		{ "KingStatue", -70, 18, 212, 2 },
		{ "RuinArch", -52, 38, 160, 1.6 },
		{ "RuinArch", 30, 40, 200, 1.5 },
		{ "SoulTree", -84, -40, 0, 1.6 },
		{ "SoulTree", -14, 44, 80, 1.1 },
		{ "SoulTree", 64, 4, 140, 1.1 },
		{ "SoulTree", 34, -46, 200, 1.3 },
		{ "SoulTree", 86, 38, 40, 1.4 },
		{ "Pillar", 44, -46, 0, 1.4 },
		{ "Pillar", 90, -14, 90, 1.4 },
		{ "Pillar", -58, 2, 30, 0.9 },
		{ "Pillar", -22, -48, 200, 1.3 },
		{ "Pillar", 24, -46, 120, 1.2 },
		{ "Rubble", -56, 28, 0, 1.6 },
		{ "Rubble", 58, 0, 120, 1.1 },
		{ "Rubble", 64, 42, 60, 1.8 },
		{ "Rubble", 46, -34, 210, 1.4 },
		{ "Rubble", -44, -46, 20, 1.8 },
		{ "Rubble", 6, 42, 300, 1.5 },
		{ "Banner", -9, -46, 180, 2.2 },
		{ "Banner", 17, -46, 180, 2.2 },
		{ "Brazier", 50, -22, 0, 1.6 },
		{ "Brazier", 62, -10, 0, 1.6 },
	})

	walls(parent)

	Props.weather(parent, 1, Enum.NormalId.Top, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(214, 180, 255), rgb(120, 60, 255)),
		Size = NumberSequence.new(0.8, 0),
		LightEmission = 1,
		Lifetime = NumberRange.new(5, 8),
		Rate = 9,
		Speed = NumberRange.new(1.5, 3.5),
		SpreadAngle = Vector2.new(20, 20),
	})
end

return Theme
