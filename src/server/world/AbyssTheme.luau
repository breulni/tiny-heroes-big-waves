-- The Abyss Gate: the last ground before the end of the world, a torn basalt platform on chains above two colliding
-- storms, crimson in the west and cyan in the east.
local Dressing = require(script.Parent.Dressing)
local Props = require(script.Parent.Props)
local Rifts = require(script.Parent.AbyssRifts)
local Void = require(script.Parent.AbyssVoid)

local rgb = Color3.fromRGB
local block = Props.block
local origin = CFrame.identity
local BASALT = Enum.Material.Basalt
local GROUND = rgb(74, 78, 98)
local CYAN, CRIMSON = rgb(40, 200, 255), rgb(255, 30, 72)
-- the solid platform, a little wider than the playfield (126 x 72)
local HALF_X, HALF_Z = 132, 78

local Theme = {}

Theme.playerSpawn = { 14, 46 }
Theme.style = {
	ground = GROUND,
	groundMaterial = BASALT,
	shoulder = rgb(50, 50, 66),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(84, 88, 110),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(170, 178, 204),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(126, 132, 160),
	kerbAlt = rgb(88, 94, 120),
	-- only kerb stones use this material, see thinKerbs
	kerbMaterial = BASALT,
	padRim = rgb(104, 110, 138),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(154, 162, 192),
	stone = rgb(100, 106, 132),
	gateStone = rgb(40, 42, 58),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(70, 225, 255),
	overgrowth = rgb(50, 54, 76),
	sealRock = "VoidRocks",
}

function Theme.buildGround(model)
	local ground = Props.solid(block(model, origin, 0, -9, 0, HALF_X * 2, 18, HALF_Z * 2, GROUND, BASALT))
	ground.Name = "Ground"
	-- nobody falls off the edge of the world
	for _, side in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local wall = block(
			model,
			origin,
			side[1] * HALF_X,
			30,
			side[2] * HALF_Z,
			if side[1] == 0 then HALF_X * 2 else 2,
			80,
			if side[2] == 0 then HALF_Z * 2 else 2,
			GROUND
		)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CanCollide = true
		wall.CastShadow = false
	end
end

-- Four long roads get more than a hundred loose kerb stones, a quarter of the part budget. Here the cracks and the
-- bright road draw the line, so only the corner posts stay.
local function thinKerbs(path)
	for _, stone in path:GetChildren() do
		if stone.Material == BASALT and stone.Size.Z > 1.6 then
			stone:Destroy()
		end
	end
end

local function embers(parent, x, color)
	local field = Dressing.hub(parent, CFrame.new(x, 1, 0), Vector3.new(HALF_X, 1, HALF_Z * 2))
	Props.emitter(field, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color:Lerp(rgb(255, 255, 255), 0.5), color),
		Size = NumberSequence.new(0.9, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(5, 8),
		Rate = 6,
		Speed = NumberRange.new(1.5, 4),
		SpreadAngle = Vector2.new(20, 20),
	})
end

function Theme.decorate(ctx)
	local parent = ctx.parent
	thinKerbs(parent.Parent.Path)
	Void.below(parent)
	Props.skyline(parent, rgb(112, 18, 54), rgb(14, 34, 78), 330, 520)
	Void.islands(parent)
	Rifts.build(ctx)
	Void.gate(parent)
	Void.drift(parent)

	Props.meshes(parent, {
		-- { key, x, z, yaw, scale, y, shadow }
		{ "VoidSpire", -58, -104, 20, 2.3, -4, false },
		{ "VoidSpire", 60, -104, 130, 2.4, -4, false },
		{ "VoidSpire", -98, -98, 220, 1.7, -6, false },
		{ "VoidSpire", 102, -98, 70, 1.8, -6, false },
		{ "VoidSpire", -150, -10, 40, 1.5, -5, false },
		{ "VoidSpire", 150, 8, 310, 1.5, -5, false },
		{ "DemonStatue", -36, -90, 180, 1.5, -1, false },
		{ "DemonStatue", 36, -90, 180, 1.5, -1, false },
		{ "RibArch", -132, -56, 90, 1.5, -1, false },
		{ "RibArch", -143, -56, 90, 1.7, -1, false },
		{ "RibArch", 132, -58, 90, 1.5, -1, false },
		{ "RibArch", 143, -58, 90, 1.7, -1, false },
		{ "RibArch", -133, 58, 90, 1.5, -1, false },
		{ "RibArch", -144, 58, 90, 1.7, -1, false },
		{ "RibArch", 133, 56, 90, 1.5, -1, false },
		{ "RibArch", 144, 56, 90, 1.7, -1, false },
	})
	embers(parent, -HALF_X / 2, CRIMSON)
	embers(parent, HALF_X / 2, CYAN)
end

return Theme
