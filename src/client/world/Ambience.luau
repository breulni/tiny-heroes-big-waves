-- Lighting and music per map, and the small motions that make the world feel alive.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local MapLighting = require(game:GetService("ReplicatedStorage").Shared.config.MapLighting)
local Sound = require(script.Parent.Sound)

local Ambience = {}

local TAG = "AmbientMotion"
local STEP = 1 / 30
local RANGE = 500
-- spinning things also rise and fall when they have an amplitude, at this pace
local BOB_PACE = 1.8

local movers = {}
-- the terrain has one colour per material for the whole world, so every place brings its own
local function paintLand(colors)
	for name, color in colors or {} do
		local ok, err = pcall(function()
			workspace.Terrain:SetMaterialColor((Enum.Material :: any)[name], color)
		end)
		if not ok then
			warn("land colour", name, err)
		end
	end
end

-- what a place changed and the value before, so its extras (exposure, stars) do not leak into the next place
local touched = {}

local function effect(class)
	local instance = Lighting:FindFirstChildOfClass(class)
	if not instance then
		instance = Instance.new(class)
		instance.Parent = Lighting
	end
	return instance
end

function Ambience.apply(place: string)
	local preset = MapLighting[place]
	if not preset then
		return
	end
	for instance, values in touched do
		for key, value in values do
			instance[key] = value
		end
	end
	table.clear(touched)
	local function copy(instance, values)
		local before = {}
		touched[instance] = before
		for key, value in values or {} do
			local ok, err = pcall(function()
				before[key] = instance[key]
				instance[key] = value
			end)
			if not ok then
				warn("lighting", key, err)
			end
		end
	end
	copy(Lighting, preset.Lighting)
	copy(effect("Atmosphere"), preset.Atmosphere)
	copy(effect("ColorCorrectionEffect"), preset.ColorCorrection)
	copy(effect("BloomEffect"), preset.Bloom)
	copy(effect("Sky"), preset.Sky)
	paintLand(preset.Land)
	-- Depth of field blurs the overview camera.
	local blur = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if blur then
		blur.Enabled = false
	end
	Sound.music(place)
end

-- The crystal skin paints only the part called Gem; the other facets copy it, each in its own shade.
local function followGem(model)
	local gem = model:FindFirstChild("Gem")
	if not gem then
		return nil
	end
	local function paint()
		local color = gem.Color
		for _, part in model:GetChildren() do
			local shade = part:GetAttribute("GemShade")
			if shade and part ~= gem then
				local towards = if shade >= 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
				part.Color = color:Lerp(towards, math.abs(shade))
			end
		end
	end
	paint()
	return gem:GetPropertyChangedSignal("Color"):Connect(paint)
end

local function add(model)
	if movers[model] then
		return
	end
	-- without a PrimaryPart it turns around its own pivot
	local home = if model.PrimaryPart then model.PrimaryPart.CFrame else model:GetPivot()
	local mover = {
		kind = model:GetAttribute("Motion"),
		speed = model:GetAttribute("Speed") or 1,
		amplitude = model:GetAttribute("Amplitude") or 0,
		axis = model:GetAttribute("Axis") or Vector3.yAxis,
		home = home,
		parts = {},
		offsets = {},
		targets = {},
		-- so that neighbours do not move in step
		phase = (home.X + home.Z) % 6.28,
		paint = followGem(model),
	}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(mover.parts, part)
			table.insert(mover.offsets, mover.home:ToObjectSpace(part.CFrame))
		end
	end
	movers[model] = mover
end

local function remove(model)
	local mover = movers[model]
	if mover and mover.paint then
		mover.paint:Disconnect()
	end
	movers[model] = nil
end

local function move(mover, now)
	local t = now * mover.speed + mover.phase
	local frame = mover.home
	if mover.kind == "spin" then
		if mover.amplitude > 0 then
			frame += Vector3.new(0, math.sin(now * BOB_PACE + mover.phase) * mover.amplitude, 0)
		end
		frame *= CFrame.fromAxisAngle(mover.axis, t % (math.pi * 2))
	else
		frame += Vector3.new(0, math.sin(t) * mover.amplitude, 0)
	end
	for i, offset in mover.offsets do
		mover.targets[i] = frame * offset
	end
	workspace:BulkMoveTo(mover.parts, mover.targets, Enum.BulkMoveMode.FireCFrameChanged)
end

local waited = 0
local function step(dt)
	waited += dt
	if waited < STEP then
		return
	end
	waited = 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()
	for _, mover in movers do
		-- other players' arenas are far away
		if (mover.home.Position - eye).Magnitude < RANGE then
			move(mover, now)
		end
	end
end

-- deferred, so the parts of a freshly arrived model are all there
local function watch(model)
	task.defer(add, model)
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, model in CollectionService:GetTagged(TAG) do
	watch(model)
end
RunService.RenderStepped:Connect(step)

return Ambience
