-- Overview camera for a run: the whole map in view, with drag to pan and wheel or pinch to zoom.
-- The player can switch to the normal avatar camera and back.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)

local CameraRig = {}

local FOV = 45
local PITCH = math.rad(56)
local MAX_ZOOM = 3
local active, overview = false, true
local origin = Vector3.zero
local zoom, pan = 1, Vector2.zero
local dragging: InputObject? = nil
local pinchStart = 1

-- Distance at which the arena fits, whatever the shape of the screen. The bottom hero bar needs some extra room.
local function fitDistance(viewport: Vector2)
	local vertical = math.tan(math.rad(FOV / 2))
	local horizontal = vertical * viewport.X / math.max(viewport.Y, 1)
	return math.max((Maps.HALF_X + 2) / horizontal, (Maps.HALF_Z * math.sin(PITCH) + 14) / vertical) + 12
end

local function clampPan()
	local limit = 1 - 1 / zoom
	pan = Vector2.new(
		math.clamp(pan.X, -Maps.HALF_X * limit, Maps.HALF_X * limit),
		math.clamp(pan.Y, -Maps.HALF_Z * limit, Maps.HALF_Z * limit)
	)
end

local function update()
	local camera = workspace.CurrentCamera
	if not active or not overview or not camera then return end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	local distance = fitDistance(camera.ViewportSize) / zoom
	-- Looking a little below the centre lifts the map above the hero bar.
	local target = origin + Vector3.new(pan.X, 0, pan.Y + 7 / zoom)
	camera.CFrame = CFrame.lookAt(target + Vector3.new(0, math.sin(PITCH), math.cos(PITCH)) * distance, target)
end

local function setZoom(value)
	zoom = math.clamp(value, 1, MAX_ZOOM)
	clampPan()
end

function CameraRig.enter(arenaOrigin: Vector3)
	origin, active, overview = arenaOrigin, true, true
	zoom, pan = 1, Vector2.zero
	update()
end

function CameraRig.exit()
	active = false
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
end

function CameraRig.toggle(): boolean
	overview = not overview
	if not overview then
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
	return overview
end

function CameraRig.isOverview()
	return active and overview
end

function CameraRig.start()
	RunService:BindToRenderStep("RunCamera", Enum.RenderPriority.Camera.Value + 1, update)
	-- Raw pointer drags are not an action with a key, so they stay on UserInputService.
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not CameraRig.isOverview() then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if not CameraRig.isOverview() then return end
		if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			setZoom(zoom * (1 + input.Position.Z * 0.15))
		elseif dragging and zoom > 1 and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local camera = workspace.CurrentCamera
			local studsPerPixel = 2 * math.tan(math.rad(FOV / 2)) * fitDistance(camera.ViewportSize) / zoom / camera.ViewportSize.Y
			pan -= Vector2.new(input.Delta.X, input.Delta.Y / math.sin(PITCH)) * studsPerPixel
			clampPan()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
	end)
	UserInputService.TouchPinch:Connect(function(_, scale, _, state)
		if not CameraRig.isOverview() then return end
		if state == Enum.UserInputState.Begin then pinchStart = zoom end
		dragging = nil
		setZoom(pinchStart * scale)
	end)
end

return CameraRig
