-- BECOME your heroes: steering, camera and smooth position for heroes that players walk around as.
-- The server decides where a hero really is; this predicts your own hero so it answers at once.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Maps = require(Shared.config.Maps)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local CameraRig = require(script.Parent.CameraRig)
local SeeThrough = require(script.Parent.SeeThrough)
local Shake = require(script.Parent.Shake)

local Possess = {}

local SEND_EVERY = 1 / 15
local KEEP_ALIVE = 0.25 -- repeat an unchanged direction, the server stops a hero that hears nothing
local TURN = 14
local CATCH_UP = 4 -- how fast the prediction is pulled to the server's position
local LATENCY = 0.12 -- the server's position is about this old
local SNAP = 22 -- studs of difference that is a correction, not lag
local ZOOM_NEAR, ZOOM_FAR = 20, 44
local FOV = 62
local AIM_FRAMES = 8 -- the player camera only takes over an angle that was set while it was Scriptable
local HEAD = 7

local heroes = {} -- [towerId] = { x, z, serverX, serverZ, yaw, moving, seen }
local mine: number? = nil
local halfX, halfZ = 0, 0 -- the playfield of this map
local origin = Vector3.zero
local subject: Part
local context: InputContext
local controls
local direction = Vector2.zero
local sentAt, sent = 0, Vector2.zero
local strikeAt, stunnedUntil = 0, 0
local aimFrames = 0
local oldZoom

local function moveVector(): Vector2
	if not controls then
		local module = Players.LocalPlayer:FindFirstChild("PlayerScripts")
			and Players.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")
		if not module then
			return Vector2.zero
		end
		controls = require(module):GetControls()
	end
	local input = controls:GetMoveVector()
	if input.Magnitude < 0.12 then
		return Vector2.zero
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local forward = Vector2.new(look.X, look.Z)
	forward = if forward.Magnitude > 0.01 then forward.Unit else Vector2.new(0, -1)
	local wish = forward * -input.Z + Vector2.new(-forward.Y, forward.X) * input.X
	return if wish.Magnitude > 1 then wish.Unit else wish
end

-- The avatar stays where it is while its player is a hero.
local function holdAvatar(hold: boolean)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		root.Anchored = hold
		-- also hides the touch jump button, STRIKE takes its place
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not hold)
	end
	return humanoid
end

local function headPosition(hero)
	return origin + Vector3.new(hero.x, HEAD, hero.z)
end

local function newHero(x, z)
	return { x = x, z = z, serverX = x, serverZ = z, yaw = math.pi, moving = false, seen = os.clock() }
end

local function take(towerId)
	local run = Store.get("run")
	local tower = run and run.towers[towerId]
	if not tower then
		return
	end
	local slot = Maps.defs[run.mapId].slots[tower.slot]
	origin = run.origin
	halfX, halfZ = Maps.half(run.mapId)
	mine = towerId
	heroes[towerId] = heroes[towerId] or newHero(slot[1], slot[2])
	direction, sent, strikeAt, stunnedUntil = Vector2.zero, Vector2.zero, 0, 0
	local player = Players.LocalPlayer
	oldZoom = oldZoom or { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }
	holdAvatar(true)
	CameraRig.hold(true)
	subject.CFrame = CFrame.new(headPosition(heroes[towerId]))
	subject.Parent = workspace
	local camera = workspace.CurrentCamera
	camera.CameraSubject = subject
	camera.FieldOfView = FOV
	player.CameraMaxZoomDistance, player.CameraMinZoomDistance = ZOOM_FAR, ZOOM_NEAR
	aimFrames = AIM_FRAMES
	context.Enabled = true
	Store.set("possess", towerId)
end

local function leave()
	if not mine then
		return
	end
	mine = nil
	context.Enabled = false
	subject.Parent = nil
	SeeThrough.update(nil)
	local player = Players.LocalPlayer
	player.CameraMinZoomDistance, player.CameraMaxZoomDistance = oldZoom[1], oldZoom[2]
	oldZoom = nil
	local humanoid = holdAvatar(false)
	local camera = workspace.CurrentCamera
	camera.CameraSubject = humanoid
	CameraRig.hold(false)
	Store.set("possess", nil)
end

function Possess.active(): number?
	return mine
end

function Possess.start(towerId: number): (boolean, any)
	local ok, message = Api.request("possess", { towerId = towerId })
	if ok then
		Store.set("selection", nil)
		take(towerId)
	end
	return ok, message
end

function Possess.stop()
	if mine then
		leave()
		Api.request("release", {})
	end
end

function Possess.strike()
	if not mine or os.clock() < strikeAt or os.clock() < stunnedUntil then
		return
	end
	strikeAt = os.clock() + Balance.STRIKE_COOLDOWN
	if not Api.request("strike", {}) then
		strikeAt = os.clock() + 0.2
	end
end

-- Seconds until the next strike, for the button.
function Possess.strikeIn(): number
	return math.max(0, strikeAt - os.clock())
end

-- Feet of a hero that a player walks around as, or nil when it stands on its own spot.
function Possess.frame(towerId: number): (CFrame?, boolean?)
	local hero = heroes[towerId]
	if not hero then
		return nil
	end
	return CFrame.new(origin + Vector3.new(hero.x, 0.3, hero.z)) * CFrame.Angles(0, hero.yaw, 0), hero.moving
end

-- The tail of the snapshot, see server/run/Snapshot.
local function readSnapshot(data: buffer)
	local run = Store.get("run")
	if not run or buffer.readu16(data, 0) ~= run.runId % 65536 then
		return
	end
	local offset = 3 + buffer.readu8(data, 2) * 6
	if buffer.len(data) <= offset then
		return
	end
	local count = buffer.readu8(data, offset)
	offset += 1
	for _ = 1, count do
		local id = buffer.readu16(data, offset)
		local x, z = buffer.readi16(data, offset + 2) / 100, buffer.readi16(data, offset + 4) / 100
		local hero = heroes[id]
		if not hero then
			hero = newHero(x, z)
			heroes[id] = hero
		end
		origin = run.origin
		hero.serverX, hero.serverZ, hero.seen = x, z, os.clock()
		if id ~= mine then
			hero.moving = buffer.readu8(data, offset + 6) == 1
		end
		offset += 7
	end
end

local function steer(hero, dt)
	local now = os.clock()
	direction = if now < stunnedUntil then Vector2.zero else moveVector()
	hero.moving = direction ~= Vector2.zero
	hero.x = math.clamp(hero.x + direction.X * Balance.DRIVE_SPEED * dt, -halfX, halfX)
	hero.z = math.clamp(hero.z + direction.Y * Balance.DRIVE_SPEED * dt, -halfZ, halfZ)
	local changed = (direction - sent).Magnitude > 0.05 or (direction == Vector2.zero and sent ~= direction)
	if (changed and now - sentAt >= SEND_EVERY) or (hero.moving and now - sentAt >= KEEP_ALIVE) then
		sentAt, sent = now, direction
		Api.steer(direction.X, direction.Y)
	end
end

local function step(dt)
	dt = math.min(dt, 0.1)
	for id, hero in heroes do
		local fromX, fromZ = hero.x, hero.z
		local lead = Vector2.zero
		if id == mine then
			steer(hero, dt)
			lead = direction * Balance.DRIVE_SPEED * LATENCY
		end
		local toX, toZ = hero.serverX + lead.X, hero.serverZ + lead.Y
		local far = (toX - hero.x) ^ 2 + (toZ - hero.z) ^ 2 > SNAP * SNAP
		local share = if far then 1 else 1 - math.exp(-(if id == mine then CATCH_UP else 12) * dt)
		hero.x += (toX - hero.x) * share
		hero.z += (toZ - hero.z) * share

		local goX, goZ = hero.x - fromX, hero.z - fromZ
		if id == mine then
			goX, goZ = direction.X, direction.Y
		end
		if hero.moving and math.abs(goX) + math.abs(goZ) > 0.01 then
			local turn = (math.atan2(-goX, -goZ) - hero.yaw + math.pi) % (2 * math.pi) - math.pi
			hero.yaw += turn * math.min(1, TURN * dt)
		end
	end
	local hero = mine and heroes[mine]
	if hero then
		subject.CFrame = CFrame.new(headPosition(hero))
	end
end

-- Runs after the player camera, which follows `subject` and handles turning and zooming on every device.
local function afterCamera()
	local hero = mine and heroes[mine]
	if not hero then
		return
	end
	local camera = workspace.CurrentCamera
	if aimFrames > 0 then
		aimFrames -= 1
		camera.CameraType = if aimFrames > 0 then Enum.CameraType.Scriptable else Enum.CameraType.Custom
		local focus = headPosition(hero)
		-- look over the hero's shoulder at the middle of the arena, where the monsters are
		local flat = Vector3.new(origin.X - focus.X, 0, origin.Z - focus.Z)
		flat = if flat.Magnitude > 4 then flat.Unit else Vector3.new(0, 0, -1)
		camera.CFrame = CFrame.lookAt(focus - flat * 24 + Vector3.new(0, 13, 0), focus)
	end
	SeeThrough.update(headPosition(hero))
	camera.CFrame *= Shake.offset(24)
end

local function onRun(run)
	if not run then
		leave()
		heroes = {}
		return
	end
	for id in heroes do
		local tower = run.towers[id]
		-- your own hero may be ahead of the state that says so
		if not tower or (not tower.driver and (id ~= mine or os.clock() - heroes[id].seen > 1)) then
			if id == mine then
				leave()
			end
			heroes[id] = nil
		end
	end
	if run.phase == "won" or run.phase == "lost" then
		leave()
	end
end

local function onEvents(events)
	for _, event in events do
		if event.t == "release" then
			if event.tower == mine then
				leave()
			end
			heroes[event.tower] = nil
		elseif event.t == "slam" and mine and table.find(event.towers, mine) then
			local run = Store.get("run")
			stunnedUntil = os.clock() + event.duration / (run and run.speed or 1)
		end
	end
end

function Possess.init()
	subject = Instance.new("Part")
	subject.Name = "HeroFocus"
	subject.Size = Vector3.one
	subject.Transparency = 1
	subject.Anchored = true
	subject.CanCollide, subject.CanQuery, subject.CanTouch = false, false, false

	context = Instance.new("InputContext")
	context.Name = "HeroKeys"
	context.Priority = 2000
	context.Sink = true
	context.Enabled = false
	local function bind(name, keys, onPress)
		local action = Instance.new("InputAction")
		action.Name = name
		action.Parent = context
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		action.Pressed:Connect(onPress)
	end
	bind("Strike", { Enum.KeyCode.Space, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonR2 }, Possess.strike)
	bind("Special", { Enum.KeyCode.Q, Enum.KeyCode.ButtonY }, function()
		if mine then
			Api.request("special", { towerId = mine })
		end
	end)
	bind("WarCry", { Enum.KeyCode.E, Enum.KeyCode.ButtonL2 }, function()
		Api.request("overdrive", {})
	end)
	bind("Leave", { Enum.KeyCode.X, Enum.KeyCode.ButtonB }, Possess.stop)
	context.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	UserInputService.InputBegan:Connect(function(input, processed)
		if mine and not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			Possess.strike()
		end
	end)
	Api.snapshot.OnClientEvent:Connect(function(data)
		if typeof(data) == "buffer" then
			readSnapshot(data)
		end
	end)
	Api.push.OnClientEvent:Connect(function(channel, data)
		if channel == "events" then
			onEvents(data)
		end
	end)
	Store.observe("run", onRun)
	Players.LocalPlayer.CharacterAdded:Connect(function(character)
		if mine then
			character:WaitForChild("HumanoidRootPart")
			holdAvatar(true)
			local camera = workspace.CurrentCamera
			camera.CameraSubject = subject
		end
	end)
	RunService:BindToRenderStep("HeroMove", Enum.RenderPriority.Camera.Value - 1, step)
	RunService:BindToRenderStep("HeroCamera", Enum.RenderPriority.Camera.Value + 2, afterCamera)
end

return Possess
