-- How much of the world this device draws. A small old phone gets the same fight without true shadows, without the
-- forest on the hills and without the stains on the ground. Any device that cannot keep up goes there too.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Store = require(script.Parent.Parent.Store)

local Detail = {}

-- a touch screen no bigger than this is a phone of ten years ago (iPhone SE, 7 and 8: 667 x 375)
local SMALL = Vector2.new(740, 390)
local SLOW = 42 -- frames per second
local PATIENCE = 6 -- seconds in a row below that
local lean = false
local slowFor = 0

local function paint(arena: Instance)
	local forest = arena:FindFirstChild("Forest")
	for _, part in forest and forest:GetDescendants() or {} do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if lean then 1 else 0
		end
	end
	local ground = arena:FindFirstChild("GroundDetail")
	for _, decal in ground and ground:GetDescendants() or {} do
		if decal:IsA("Decal") then
			decal.LocalTransparencyModifier = if lean then 1 else 0
		end
	end
end

local function arenas(action: (Instance) -> ())
	for _, child in workspace:GetChildren() do
		if string.sub(child.Name, 1, 6) == "Arena_" then
			action(child)
		end
	end
end

local function goLean()
	if not lean then
		lean = true
		Lighting.GlobalShadows = false
		arenas(paint)
	end
end

function Detail.isLean(): boolean
	return lean
end

local function look()
	local camera = workspace.CurrentCamera
	local size = camera and camera.ViewportSize or Vector2.zero
	local long, short = math.max(size.X, size.Y), math.min(size.X, size.Y)
	if UserInputService.TouchEnabled and short > 1 and long <= SMALL.X and short <= SMALL.Y then
		goLean()
	end
end

function Detail.start()
	look()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(look)
	end
	workspace.ChildAdded:Connect(function(child)
		if lean and string.sub(child.Name, 1, 6) == "Arena_" then
			task.wait(1) -- until the parts are here
			paint(child)
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if lean or not Store.get("run") then
			return
		end
		-- one long hitch is not a slow phone
		slowFor = if dt > 1 / SLOW then slowFor + math.min(dt, 0.1) else math.max(0, slowFor - dt * 2)
		if slowFor > PATIENCE then
			goLean()
		end
	end)
end

return Detail
