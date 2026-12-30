-- Overview camera for a run: every road that is in use in view, with drag to pan and wheel or pinch to zoom.
-- When a gate is about to open the view widens to its road, until the player takes the camera.
-- The player can switch to the normal avatar camera and back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Maps = require(game:GetService("ReplicatedStorage").Shared.config.Maps)
local Shake = require(script.Parent.Shake)

local CameraRig = {}

local FOV = 45
local PITCH = math.rad(54)
local CLOSEST = 45 -- studs, the furthest a player can zoom in
local COMFORT = 125 -- studs: closer than this the camera does not come by itself
local ROADSIDE = 20 -- hero spots this close to a road belong to the view of that road
local active, overview = false, true
local held = false -- Possess has the camera
local origin = Vector3.zero
local zoom, pan = 1, Vector2.zero
local dragging: InputObject? = nil
local pinchStart = 1
-- Back in the lobby the camera would keep looking wherever the run pointed it. For a few frames it is put
-- behind the avatar, looking at the plaza. That only sticks while it is Scriptable: the avatar camera
-- keeps its own angle and picks up ours when it takes over again.
local LOBBY_FRAMES = 12
local lobbyFrames = 0
-- Moving the view over a short time instead of cutting: { from = CFrame, fov, at, time }
local glide: any = nil
-- The camera leaves its post to look at something: { at, time, getFrame, height }
local swoop: any = nil
local SWOOP_IN, SWOOP_OUT, SWOOP_FOV = 0.55, 0.6, 52

-- Free space the HUD needs, as share of the screen: sides, top bar, hero bar.
local HUD_SHIFT = 5 -- studs
local SIDE, TOP, BOTTOM = 0.03, 0.13, 0.33
local whole, used = nil :: any, nil :: any -- what has to be in view: the map, and the roads in use
local fitted = { viewport = Vector2.zero, distance = 150, centerX = 0, centerZ = 0 }
local halfX, halfZ = 0, 0
local shownRoads = 0
local touched = false -- the player moved the camera, so it stays where they put it

local function nearRoad(slot, path)
	for i = 1, #path - 1 do
		local from, to = path[i], path[i + 1]
		local x = math.clamp(slot[1], math.min(from[1], to[1]), math.max(from[1], to[1]))
		local z = math.clamp(slot[2], math.min(from[2], to[2]), math.max(from[2], to[2]))
		if (slot[1] - x) ^ 2 + (slot[2] - z) ^ 2 < ROADSIDE * ROADSIDE then
			return true
		end
	end
	return false
end

local function measure(map, roads)
	local bounds = { left = math.huge, right = -math.huge, far = math.huge, near = -math.huge }
	local function add(point)
		bounds.left = math.min(bounds.left, point[1] - 4)
		bounds.right = math.max(bounds.right, point[1] + 4)
		bounds.far = math.min(bounds.far, point[2] - 4)
		bounds.near = math.max(bounds.near, point[2] + 4)
	end
	for _, index in roads do
		for _, point in map.paths[index] do
			add(point)
		end
		for _, slot in map.slots do
			if nearRoad(slot, map.paths[index]) then
				add(slot)
			end
		end
	end
	return bounds
end

-- The closest camera position that shows these bounds between the HUD bars: distance, centre x, centre z.
local function closest(bounds, viewport: Vector2)
	-- A little to the right, because the HUD buttons sit on the left.
	local centerX = (bounds.left + bounds.right) / 2 - HUD_SHIFT
	local vertical = math.tan(math.rad(FOV / 2))
	local horizontal = vertical * viewport.X / math.max(viewport.Y, 1)
	local sin, cos = math.sin(PITCH), math.cos(PITCH)
	local halfWidth = (bounds.right - bounds.left) / 2
	-- Screen position (-1 bottom .. 1 top) and depth of a ground point z studs in front of the camera target.
	local function project(z, distance)
		local depth = distance - z * cos
		return -z * sin / depth / vertical, depth
	end
	local centerZ = 0
	for distance = 60, 400, 2 do
		-- Slide the target until the near edge touches the hero bar, then check the other edges.
		local low, high = bounds.near - 200, bounds.near + 200
		for _ = 1, 20 do
			local middle = (low + high) / 2
			if project(bounds.near - middle, distance) < -1 + 2 * BOTTOM then
				low = middle
			else
				high = middle
			end
		end
		centerZ = high
		local top = project(bounds.far - high, distance)
		local _, nearDepth = project(bounds.near - high, distance)
		if top <= 1 - 2 * TOP and (halfWidth + HUD_SHIFT) / nearDepth / horizontal <= 1 - 2 * SIDE then
			return distance, centerX, centerZ
		end
	end
	return 400, centerX, centerZ
end

local function showUsed(viewport: Vector2)
	local distance, x, z = closest(used, viewport)
	zoom = math.max(1, fitted.distance / math.max(distance, COMFORT))
	pan = if zoom > 1 then Vector2.new(x - fitted.centerX, z - fitted.centerZ) else Vector2.zero
end

local function fit(viewport: Vector2)
	if fitted.viewport == viewport then
		return
	end
	fitted.viewport = viewport
	fitted.distance, fitted.centerX, fitted.centerZ = closest(whole, viewport)
	if not touched then
		showUsed(viewport)
	end
end

local function clampPan()
	-- the hero bar covers the near edge, so the view may slide a little further than the zoom alone asks for
	local limit = math.min(1, (1 - 1 / zoom) * 1.5)
	pan = Vector2.new(
		math.clamp(pan.X, -halfX * limit, halfX * limit),
		math.clamp(pan.Y, -halfZ * limit, halfZ * limit)
	)
end

local function faceLobby(camera: Camera)
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart then
		lobbyFrames -= 1
		camera.CameraType = if lobbyFrames > 0 then Enum.CameraType.Scriptable else Enum.CameraType.Custom
		local focus = rootPart.Position + Vector3.new(0, 3.5, 0)
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, 0.8, 14), focus)
	end
end

local function overviewFrame()
	local distance = fitted.distance / zoom
	local target = origin + Vector3.new(fitted.centerX + pan.X, 0, fitted.centerZ + pan.Y)
	local eye = target + Vector3.new(0, math.sin(PITCH), math.cos(PITCH)) * distance
	return CFrame.lookAt(eye, target), distance
end

local function smooth(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

local function endSwoop()
	if swoop then
		swoop = nil
		local camera = workspace.CurrentCamera
		glide = { from = camera.CFrame, fov = camera.FieldOfView, at = os.clock(), time = SWOOP_OUT }
	end
end

-- Over the path in front of the monster, with the gate behind it: heroes stand beside the path, so the view is free.
local function swoopFrame(home, distance)
	local spot = swoop.getFrame()
	local passed = os.clock() - swoop.at
	if not spot or passed > swoop.time then
		endSwoop()
		return home, distance, FOV
	end
	local height = swoop.height
	local eye = spot * Vector3.new(-1.5, height * 0.95 + 5, -height * 1.5 - 9)
	local close = CFrame.lookAt(eye, spot.Position + Vector3.new(0, height * 0.32, 0))
	local a = smooth(passed / SWOOP_IN)
	return home:Lerp(close, a), distance + (30 - distance) * a, FOV + (SWOOP_FOV - FOV) * a
end

local function update()
	local camera = workspace.CurrentCamera
	if camera and not active and lobbyFrames > 0 then
		faceLobby(camera)
	end
	if held or not active or not camera then
		return
	end
	if not overview then
		camera.CFrame *= Shake.offset(24)
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	fit(camera.ViewportSize)
	local frame, distance = overviewFrame()
	local fov = FOV
	if swoop then
		frame, distance, fov = swoopFrame(frame, distance)
	end
	if glide then
		local a = (os.clock() - glide.at) / glide.time
		if a >= 1 then
			glide = nil
		else
			frame = glide.from:Lerp(frame, smooth(a))
			fov = glide.fov + (fov - glide.fov) * smooth(a)
		end
	end
	camera.FieldOfView = fov
	camera.CFrame = frame * Shake.offset(distance)
end

local function setZoom(value)
	touched = true
	zoom = math.clamp(value, 1, fitted.distance / CLOSEST)
	clampPan()
end

-- Thumbstick and jump button only take up space while looking at the whole map.
local function updateControls()
	GuiService.TouchControlsEnabled = held or not (active and overview)
end

local function use(mapId, wave)
	-- one wave ahead: the gate already cracks, and there is still time to place heroes
	local roads = Maps.openPaths(mapId, wave + 1)
	shownRoads = #roads
	used = measure(Maps.defs[mapId], roads)
end

function CameraRig.enter(arenaOrigin: Vector3, mapId: string, wave: number)
	local roads = {}
	for index in Maps.defs[mapId].paths do
		roads[index] = index
	end
	whole = measure(Maps.defs[mapId], roads)
	use(mapId, wave)
	halfX, halfZ = Maps.half(mapId)
	fitted.viewport, touched = Vector2.zero, false
	origin, active, overview = arenaOrigin, true, true
	lobbyFrames = 0
	glide, swoop = nil, nil
	zoom, pan = 1, Vector2.zero
	update()
	updateControls()
end

-- Called with every new state of the run; does something when another road comes into use.
function CameraRig.widen(mapId: string, wave: number)
	if not active or #Maps.openPaths(mapId, wave + 1) <= shownRoads then
		return
	end
	use(mapId, wave)
	if touched then
		return
	end
	if overview and not held then
		local camera = workspace.CurrentCamera
		glide = { from = camera.CFrame, fov = camera.FieldOfView, at = os.clock(), time = 1.6 }
	end
	showUsed(fitted.viewport)
end

function CameraRig.exit()
	active = false
	glide, swoop = nil, nil
	lobbyFrames = LOBBY_FRAMES
	updateControls()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
end

function CameraRig.toggle(): boolean
	glide, swoop = nil, nil
	overview = not overview
	updateControls()
	if not overview then
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
	return overview
end

-- While a player is a hero, Possess moves the camera. Letting go gives back the view they had.
function CameraRig.hold(on: boolean)
	held = on
	dragging, swoop, glide = nil, nil, nil
	updateControls()
	if not on and active and overview then
		local camera = workspace.CurrentCamera
		glide = { from = camera.CFrame, fov = camera.FieldOfView, at = os.clock(), time = 0.7 }
	end
	if not on and active and not overview then
		workspace.CurrentCamera.FieldOfView = 70
	end
end

-- Flies to something for a moment and back; any touch ends it. getFrame returns where it is and which way it looks.
-- Never takes the camera from someone who is using it.
function CameraRig.swoop(getFrame: () -> CFrame?, height: number, seconds: number)
	if not CameraRig.isOverview() or dragging or swoop then
		return
	end
	swoop = { at = os.clock(), time = seconds, getFrame = getFrame, height = height }
end

CameraRig.shake = Shake.add
CameraRig.offset = Shake.offset

function CameraRig.isOverview()
	return active and overview and not held
end

function CameraRig.start()
	Players.LocalPlayer.CharacterAdded:Connect(function()
		lobbyFrames = LOBBY_FRAMES
	end)
	RunService:BindToRenderStep("RunCamera", Enum.RenderPriority.Camera.Value + 1, update)
	-- Raw pointer drags are not an action with a key, so they stay on UserInputService.
	UserInputService.InputBegan:Connect(function(input, processed)
		endSwoop()
		if processed or not CameraRig.isOverview() then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if not CameraRig.isOverview() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			endSwoop()
			setZoom(zoom * (1 + input.Position.Z * 0.15))
		elseif
			dragging
			and zoom > 1
			and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement)
		then
			local camera = workspace.CurrentCamera
			local studsPerPixel = 2
				* math.tan(math.rad(FOV / 2))
				* fitted.distance
				/ zoom
				/ camera.ViewportSize.Y
			touched = true
			pan -= Vector2.new(input.Delta.X, input.Delta.Y / math.sin(PITCH)) * studsPerPixel
			clampPan()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = nil
		end
	end)
	UserInputService.TouchPinch:Connect(function(_, scale, _, state)
		endSwoop()
		if not CameraRig.isOverview() then
			return
		end
		if state == Enum.UserInputState.Begin then
			pinchStart = zoom
		end
		dragging = nil
		setZoom(pinchStart * scale)
	end)
end

return CameraRig
