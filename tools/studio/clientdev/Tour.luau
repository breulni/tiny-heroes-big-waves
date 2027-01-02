-- Studio only: walks the hero for a test, sets up the same view twice and measures a frame.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SceneAnalysisService = game:GetService("SceneAnalysisService")
local client = script.Parent.Parent:WaitForChild("Client")
local Store = require(client.Store)
local Fight = require(client.world.Fight)
local MonsterView = require(client.world.MonsterView)

local Tour = {}

local KEEP = { Warrior = 6, Paladin = 6, Mage = 26, Ranger = 30 }
local player = Players.LocalPlayer
local botOn = false
Tour.skills = false

local function think()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not Store.get("fighting") then
		return
	end
	local best, closest
	MonsterView.each(function(monster)
		local at = monster.model:GetPivot().Position
		local far = (at - root.Position).Magnitude
		if not closest or far < closest then
			best, closest = at, far
		end
	end)
	local keep = KEEP[player:GetAttribute("Hero")] or 6
	humanoid:MoveTo(if best and closest > keep + 3 then best else root.Position)
	Fight.press(best ~= nil and closest < keep + 12)
	if Tour.skills and best and closest < keep + 6 then
		task.spawn(Fight.skill)
	end
end

-- on = the hero runs to the closest monster and keeps hitting; skills = also uses the big attack
function Tour.bot(on: boolean, skills: boolean?)
	Tour.skills = skills == true
	if on and not botOn then
		botOn = true
		task.spawn(function()
			while botOn do
				think()
				task.wait(0.15)
			end
			Fight.press(false)
		end)
	elseif not on then
		botOn = false
	end
end

-- Into the fight with the camera behind the hero, looking over the monsters.
function Tour.look(at: Vector3?)
	Fight.stop()
	task.wait(0.1)
	Fight.start()
	if at then
		task.wait(0.4)
		local camera = workspace.CurrentCamera
		local root = player.Character.HumanoidRootPart
		local flat = (at - root.Position) * Vector3.new(1, 0, 1)
		camera.CameraType = Enum.CameraType.Scriptable
		local focus = root.Position + Vector3.new(0, 3, 0)
		for _ = 1, 6 do
			camera.CFrame = CFrame.lookAt(focus - flat.Unit * 23 + Vector3.new(0, 12, 0), focus)
			RunService.RenderStepped:Wait()
		end
		camera.CameraType = Enum.CameraType.Custom
	end
end

-- Frames per second, triangles and draw calls of what is in view.
function Tour.measure(seconds: number?)
	local frames, slowest, began, last = 0, 0, os.clock(), os.clock()
	while os.clock() - began < (seconds or 3) do
		RunService.RenderStepped:Wait()
		slowest = math.max(slowest, os.clock() - last)
		last = os.clock()
		frames += 1
	end
	local rate = frames / (os.clock() - began)
	local data = SceneAnalysisService:GetTriangleCompositionAsync()
	local parts = {}
	for _, pass in data.Children do
		table.insert(parts, `{pass.Name} {pass.Sizes.Triangles}/{pass.Sizes.Drawcalls}`)
	end
	return string.format(
		"%.0f fps, slowest %.0f ms, %d triangles, %d draws (%s)",
		rate,
		slowest * 1000,
		data.Sizes.Triangles,
		data.Sizes.Drawcalls,
		table.concat(parts, ", ")
	)
end

-- What the client knows, for a test script that has no access to the modules of the game.
function Tour.know(key: string, field: string?)
	local value = Store.get(key)
	return if field and value then value[field] else value
end

return Tour
