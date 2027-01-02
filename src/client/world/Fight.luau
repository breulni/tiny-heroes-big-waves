-- FIGHT: you are your own hero. The avatar walks with the normal Roblox controls and the normal camera; this adds
-- the attack and skill buttons and turns you towards what you hit. The server decides what is hit and how hard.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local CameraRig = require(script.Parent.CameraRig)
local FighterView = require(script.Parent.FighterView)
local Glance = require(script.Parent.Glance)
local HeroMoments = require(script.Parent.HeroMoments)
local MonsterView = require(script.Parent.MonsterView)
local SeeThrough = require(script.Parent.SeeThrough)
local Shake = require(script.Parent.Shake)
local Sound = require(script.Parent.Sound)

local Fight = {}

local ZOOM_NEAR, ZOOM_FAR = 21, 50
local ZOOM_BOSS = 32 -- with a boss close by the camera steps back, so you see what it winds up
local BOSS_RANGE = 48
local FOV = 66
local AIM_FRAMES = 8 -- the player camera only takes over an angle that was set while it was Scriptable
local FACE_TIME = 0.28 -- seconds you keep looking at what you hit, also while walking away
local FIRST_WAVE_WAIT = 0.4
local FIRST_LOOK = 1.2 -- seconds a new player sees the arena before standing in it, and again before the horde comes

local player = Players.LocalPlayer
local on = false
local held = false -- the attack button or key is down
local tapped = false -- a short tap is always one blow
local attackAt, skillAt = 0, 0
local step, steppedAt = 0, -100
local aimFrames = 0
local faceUntil = 0
local oldZoom
local context: InputContext
local runId
local startedWave = false

local function parts(): (Model?, BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return character, root :: BasePart?, humanoid
end

function Fight.classId(): string?
	return player:GetAttribute("Hero")
end

function Fight.class(): any?
	local id = Fight.classId()
	return id and Classes.defs[id]
end

function Fight.isDown(): boolean
	return player:GetAttribute("HeroDown") == true
end

local function canFight(): boolean
	local run = Store.get("run")
	return run ~= nil and run.phase ~= "won" and run.phase ~= "lost" and Fight.class() ~= nil
end

-- Without jumping the touch jump button is gone too, ATTACK takes its place.
local function setJumping(allowed: boolean)
	local _, _, humanoid = parts()
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, allowed)
		humanoid.AutoRotate = true
	end
end

function Fight.active(): boolean
	return on
end

function Fight.start()
	local _, root, humanoid = parts()
	if on or not canFight() or not root or not humanoid then
		return
	end
	on, held, tapped = true, false, false
	oldZoom = { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }
	setJumping(false)
	CameraRig.hold(true)
	local camera = workspace.CurrentCamera
	camera.CameraSubject = humanoid
	camera.FieldOfView = FOV
	player.CameraMaxZoomDistance, player.CameraMinZoomDistance = ZOOM_FAR, ZOOM_NEAR
	aimFrames = AIM_FRAMES
	context.Enabled = true
	Store.set("selection", nil)
	Store.set("fighting", true)
	HeroMoments.enter(root.Position - Vector3.new(0, 3, 0), 6, true)
	Sound.play("possess")
end

function Fight.stop()
	if not on then
		return
	end
	on, held, tapped = false, false, false
	Glance.stop()
	context.Enabled = false
	SeeThrough.update(nil)
	player.CameraMinZoomDistance, player.CameraMaxZoomDistance = oldZoom[1], oldZoom[2]
	setJumping(true)
	CameraRig.hold(false)
	Store.set("fighting", false)
end

function Fight.toggle()
	if on then
		Fight.stop()
	else
		Fight.start()
	end
end

-- The attack button: hold it to keep attacking.
function Fight.press(down: boolean)
	held = down
	tapped = tapped or down
end

-- Seconds until the next blow and the next skill, for the buttons.
function Fight.attackIn(): number
	return math.max(0, attackAt - os.clock())
end

function Fight.skillIn(): number
	return math.max(0, skillAt - os.clock())
end

-- The monster the server is going to pick: the closest one, for a ranger the closest one in front.
local function prey(root: BasePart, def): (Vector3?, number?)
	local best, closest, ahead
	local id
	local look = root.CFrame.LookVector
	MonsterView.each(function(monster)
		local at = monster.model:GetPivot().Position
		local way = Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z)
		local far = way.Magnitude
		if far > def.attack.reach then
			return
		end
		local front = def.attack.pierce ~= nil and far > 0.1 and way.Unit:Dot(look) > 0.25
		if not best or (front and not ahead) or (front == ahead and far < closest) then
			best, closest, ahead, id = at, far, front, monster.id
		end
	end)
	return best, id
end

local function face(root: BasePart, humanoid: Humanoid, target: Vector3?)
	if not target then
		return
	end
	local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	if flat.Magnitude > 1 then
		humanoid.AutoRotate = false
		faceUntil = os.clock() + FACE_TIME
		root.CFrame = CFrame.lookAlong(root.Position, flat)
	end
end

local function attack()
	local def = Fight.class()
	local _, root, humanoid = parts()
	if not def or not root or not humanoid then
		return
	end
	local now = os.clock()
	attackAt = now + def.attack.interval
	step = if now - steppedAt > Classes.COMBO_BREAK then 1 else step % Classes.COMBO + 1
	steppedAt = now
	local target, id = prey(root, def)
	if humanoid.MoveDirection.Magnitude < 0.1 then
		face(root, humanoid, target)
	end
	-- Running: the legs go where the player steers, only the upper body turns to the monster.
	FighterView.swing(player, Fight.classId() :: string, step, function()
		return id and MonsterView.position(id)
	end)
	task.spawn(Api.request, "attack")
end

-- The server let your hero attack by itself, because you did not..
local function onAuto(event)
	local _, root, humanoid = parts()
	if root and humanoid and humanoid.MoveDirection.Magnitude < 0.1 then
		face(root, humanoid, event.targets[1] and MonsterView.position(event.targets[1]))
	end
end

function Fight.skill()
	local def = Fight.class()
	if not on or not def or Fight.isDown() or os.clock() < skillAt then
		return
	end
	skillAt = os.clock() + 1 -- until the answer is here
	local ok, result = Api.request("skill")
	skillAt = os.clock() + (if ok then result.wait else 0.3)
	return ok, result
end

local function beforeCamera()
	local now = os.clock()
	if on and (held or tapped) and now >= attackAt and not Fight.isDown() then
		tapped = false
		attack()
	end
	if faceUntil > 0 and now > faceUntil then
		faceUntil = 0
		local _, _, humanoid = parts()
		if humanoid then
			humanoid.AutoRotate = true
		end
	end
end

local lookedAt = 0
local function makeRoom(root: BasePart)
	if os.clock() - lookedAt < 0.5 then
		return
	end
	lookedAt = os.clock()
	local near = ZOOM_NEAR
	MonsterView.each(function(monster)
		if
			monster.def.boss
			and (monster.model:GetPivot().Position - root.Position).Magnitude < BOSS_RANGE
		then
			near = ZOOM_BOSS
		end
	end)
	if player.CameraMinZoomDistance ~= near then
		player.CameraMinZoomDistance = near
	end
end

local function afterCamera()
	local _, root = parts()
	local run = Store.get("run")
	if not on or not root or not run then
		return
	end
	local camera = workspace.CurrentCamera
	local focus = root.Position + Vector3.new(0, 3, 0)
	if aimFrames > 0 then
		aimFrames -= 1
		camera.CameraType = if aimFrames > 0 then Enum.CameraType.Scriptable else Enum.CameraType.Custom
		-- over the shoulder at the boss, or else at the middle of the arena where the monsters are
		local at, back = run.origin, 1
		MonsterView.each(function(monster)
			if monster.def.boss then
				at, back = monster.model:GetPivot().Position, ZOOM_BOSS / 26.5
			end
		end)
		local flat = Vector3.new(at.X - focus.X, 0, at.Z - focus.Z)
		flat = if flat.Magnitude > 4 then flat.Unit else Vector3.new(0, 0, -1)
		camera.CFrame = CFrame.lookAt(focus + (flat * -21 + Vector3.new(0, 16, 0)) * back, focus)
	end
	Glance.step(camera, focus)
	makeRoom(root)
	SeeThrough.update(focus)
	camera.CFrame *= Shake.offset(24)
end

-- The very first battle: no menus and no building, straight at the monsters. The first defender comes after that
-- (see ui/Tutorial); the hero alone holds the first wave.
local function firstBattle(run)
	local profile = Store.get("profile")
	if not profile or profile.stats.runs > 0 or run.wave > 1 or run.phase ~= "prep" then
		return
	end
	if run.leader ~= player.UserId or #run.players > 1 or next(run.towers) then
		return
	end
	local id = run.runId
	local function still(): boolean
		local now = Store.get("run")
		return now ~= nil and now.runId == id and now.phase == "prep" and not next(now.towers)
	end
	task.delay(FIRST_LOOK, function()
		if still() then
			Fight.start()
			task.wait(FIRST_LOOK)
			if still() then
				Api.request("startWave")
			end
		end
	end)
end

local function onRun(run)
	if not run or run.runId ~= runId then
		Fight.stop()
		runId = run and run.runId
		startedWave = run ~= nil and (run.wave > 1 or run.phase ~= "prep")
		attackAt, skillAt = 0, 0
		if run then
			firstBattle(run)
		end
	end
	if not run then
		return
	end
	if run.phase == "won" or run.phase == "lost" then
		Fight.stop()
	elseif run.phase == "wave" and not startedWave then
		-- The first monsters come: this is what the game is about, so everybody gets into it by themselves.
		startedWave = true
		task.delay(FIRST_WAVE_WAIT, function()
			local now = Store.get("run")
			if now and now.runId == run.runId and not Store.get("selection") then
				Fight.start()
			end
		end)
	end
end

function Fight.init()
	FighterView.onAuto = onAuto
	context = Instance.new("InputContext")
	context.Name = "FightKeys"
	context.Priority = 2000
	context.Sink = true
	context.Enabled = false
	local function bind(name, keys, onPress, onRelease)
		local action = Instance.new("InputAction")
		action.Name = name
		action.Parent = context
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		action.Pressed:Connect(onPress)
		if onRelease then
			action.Released:Connect(onRelease)
		end
	end
	local function down()
		Fight.press(true)
	end
	local function up()
		Fight.press(false)
	end
	bind("Attack", { Enum.KeyCode.Space, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonR2 }, down, up)
	-- the keyboard letters for the rest are in ui/Hud, they work in both views
	bind("Build", { Enum.KeyCode.ButtonB }, Fight.stop)
	bind("Skill", { Enum.KeyCode.Q, Enum.KeyCode.ButtonY }, Fight.skill)
	bind("WarCry", { Enum.KeyCode.ButtonL2 }, function()
		Api.request("overdrive", {})
	end)
	context.Parent = player:WaitForChild("PlayerGui")

	UserInputService.InputBegan:Connect(function(input, processed)
		if on and not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			down()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if on and input.UserInputType == Enum.UserInputType.MouseButton1 then
			up()
		end
	end)
	Store.observe("run", onRun)
	player.CharacterAdded:Connect(function(character)
		if on then
			character:WaitForChild("Humanoid")
			setJumping(false)
			aimFrames = AIM_FRAMES
		end
	end)
	RunService:BindToRenderStep("FightMove", Enum.RenderPriority.Input.Value + 1, beforeCamera)
	RunService:BindToRenderStep("FightCamera", Enum.RenderPriority.Camera.Value + 2, afterCamera)
end

return Fight
