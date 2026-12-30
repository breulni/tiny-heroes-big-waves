-- Builds the low poly model of a hero. build(heroId, form 1..4, skinId?) -> Model
-- The model faces -Z, has an invisible PrimaryPart "Root" at foot level with a "Muzzle" attachment,
-- the attribute Height, and a sub-model "Swing" with its WorldPivot on the joint.
-- Champions also have a sub-model "Orbit" that the client turns.
local Heroes = require(script.Parent.Parent.config.Heroes)
local Skins = require(script.Parent.Parent.config.Skins)
local PartKit = require(script.Parent.PartKit)

local HeroModels = {}

local HEIGHTS = { 4, 5, 6.2, 9.4 }

local builders = {}
for _, heroId in Heroes.ORDER do
	builders[heroId] = require(script.Parent.heroes[heroId])
end

local function paletteFor(heroId, skinId)
	local skin = type(skinId) == "string" and Skins.defs[skinId] or nil
	if skin and skin.kind == "hero" and skin.heroId == heroId then
		return skin.palette
	end
	return builders[heroId].palette
end

local function top(part)
	local cf, half = part.CFrame, part.Size / 2
	local reach = math.abs(cf.RightVector.Y) * half.X
		+ math.abs(cf.UpVector.Y) * half.Y
		+ math.abs(cf.LookVector.Y) * half.Z
	return cf.Position.Y + reach
end

local function scaleModel(model, factor)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local cf = item.CFrame
			item.Size *= factor
			item.CFrame = cf.Rotation + cf.Position * factor
		elseif item:IsA("Model") then
			item.WorldPivot = CFrame.new(item.WorldPivot.Position * factor)
		end
	end
end

function HeroModels.build(heroId, form, skinId)
	local builder = builders[heroId]
	assert(builder, "unknown hero " .. tostring(heroId))
	form = math.clamp(math.floor(tonumber(form) or 1), 1, #HEIGHTS)

	local model = Instance.new("Model")
	model.Name = heroId
	local kit = PartKit.new(model)
	local palette = paletteFor(heroId, skinId)
	builder.build(kit, form, palette)
	kit:base(form)
	if form == 4 then
		kit:orbit(palette.accent:Lerp(PartKit.colors.gold, 0.35))
	end

	local highest = 0
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			highest = math.max(highest, top(item))
		end
	end
	local factor = HEIGHTS[form] / highest
	scaleModel(model, factor)

	local root = kit:box(Vector3.one, Vector3.zero, Color3.new(1, 1, 1), { transparency = 1 })
	root.Name = "Root"
	model.PrimaryPart = root

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = kit.muzzlePos * factor
	muzzle.Parent = root

	model:SetAttribute("Height", HEIGHTS[form])
	return model
end

return HeroModels
