-- Builds the model of a hero. build(heroId, form 1..4, skinId?) -> Model
-- The model faces -Z, has an invisible PrimaryPart "Root" at foot level with a "Muzzle" attachment and the
-- attribute Height. The weapon arm is the sub model "ArmR"; the dragon has "WingL" and "WingR" instead.
-- Champions also have a sub model "Orbit" that the client turns.
local Shared = script.Parent.Parent
local Heroes = require(Shared.config.Heroes)
local Skins = require(Shared.config.Skins)
local Models = require(Shared.Models)

local HeroModels = {}

local HEIGHTS = { 4.4, 5.2, 6.2, 8.4 }
local LOW = { DragonPupDodo = 0.8 } -- a dragon is wide, so it stands lower than the others
-- Ring under the feet: iron, silver, gold. The level has to read from the overview camera.
local RINGS = {
	nil :: any,
	{ size = 3.4, color = Color3.fromRGB(150, 96, 58) },
	{ size = 3.9, color = Color3.fromRGB(176, 194, 214) },
	{ size = 5.4, color = Color3.fromRGB(255, 190, 70) },
}
HeroModels.COLORS = {
	BakerBram = Color3.fromRGB(255, 130, 40),
	FisherFinn = Color3.fromRGB(60, 210, 220),
	BeeKeeperBea = Color3.fromRGB(255, 195, 50),
	BlacksmithBerta = Color3.fromRGB(255, 90, 50),
	GardenerGwen = Color3.fromRGB(110, 230, 90),
	PiratePip = Color3.fromRGB(90, 240, 170),
	WizardWisp = Color3.fromRGB(90, 190, 255),
	DragonPupDodo = Color3.fromRGB(255, 70, 40),
}

local function detail(parent, shape, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function ring(model, form, glow)
	local spec = RINGS[form]
	if not spec then
		return
	end
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local cylinder = Enum.PartType.Cylinder
	detail(
		model,
		cylinder,
		Vector3.new(0.12, spec.size, spec.size),
		CFrame.new(0, 0.06, 0) * flat,
		spec.color,
		Enum.Material.Metal
	)
	local inner = spec.size - 0.7
	if form == 4 then
		-- a thin line of light in the hero's own color
		local line = Vector3.new(0.13, inner, inner)
		detail(model, cylinder, line, CFrame.new(0, 0.065, 0) * flat, glow, Enum.Material.Neon)
		inner -= 0.45
	end
	detail(
		model,
		cylinder,
		Vector3.new(0.14, inner, inner),
		CFrame.new(0, 0.07, 0) * flat,
		Color3.fromRGB(38, 36, 44),
		Enum.Material.Slate
	)
end

-- Three slivers of light that circle a champion.
local function orbit(model, color)
	local group = Instance.new("Model")
	group.Name = "Orbit"
	group.WorldPivot = CFrame.new(0, 3.4, 0)
	for i = 1, 3 do
		local turn = CFrame.Angles(0, i * math.pi * 2 / 3, 0) * CFrame.new(0, 2.6 + i * 0.7, 3.3)
		detail(
			group,
			Enum.PartType.Block,
			Vector3.new(0.14, 0.7, 0.14),
			turn * CFrame.Angles(0.3, 0.8, 0.3),
			color,
			Enum.Material.Neon
		)
	end
	group.Parent = model
end

local function tint(model, heroId, skinId)
	local skin = type(skinId) == "string" and Skins.defs[skinId] or nil
	local palette = skin and skin.kind == "hero" and skin.heroId == heroId and skin.palette
	for _, item in model:GetDescendants() do
		if item:IsA("Folder") and item.Name == "Skin" then
			local surface = item:FindFirstChildOfClass("SurfaceAppearance")
			if palette and surface then
				surface.Color = palette.primary:Lerp(Color3.new(1, 1, 1), 0.3)
				surface.Parent = item.Parent
			end
			item:Destroy()
		end
	end
	return palette
end

function HeroModels.build(heroId, form, skinId)
	assert(Heroes.defs[heroId], "unknown hero " .. tostring(heroId))
	form = math.clamp(math.floor(tonumber(form) or 1), 1, #HEIGHTS)
	local model = Models.clone(`hero/{heroId}/{form}`)
	model.Name = heroId
	local height = HEIGHTS[form] * (LOW[heroId] or 1)
	model:ScaleTo(height / Models.height(model))

	local palette = tint(model, heroId, skinId)
	local glow = if palette then palette.accent else HeroModels.COLORS[heroId]
	ring(model, form, glow)
	if form == 4 then
		orbit(model, glow)
	end

	local root =
		detail(model, Enum.PartType.Block, Vector3.one, CFrame.identity, glow, Enum.Material.SmoothPlastic)
	root.Name = "Root"
	root.Transparency = 1
	model.PrimaryPart = root
	local arm = model:FindFirstChild("ArmR")
	local mesh = arm and arm:FindFirstChildWhichIsA("BasePart")
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = if mesh
		then Vector3.new(mesh.Position.X, height * 0.7, mesh.Position.Z - mesh.Size.Z / 2)
		else Vector3.new(0, height * 0.65, -height * 0.4)
	muzzle.Parent = root
	model:SetAttribute("Height", height)
	return model
end

return HeroModels
