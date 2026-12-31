-- What the ground does to the heroes of the players: the own one runs faster or slower, everyone shows it, and the
-- first time in a mission a line of text says why. The server decides the damage with the same numbers.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Terrain = require(Shared.Terrain)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Parent.ui.Kit)
local Toast = require(script.Parent.Parent.ui.Toast)
local Sound = require(script.Parent.Sound)

local Footing = {}

local rgb = Color3.fromRGB
local PARTICLES = "rbxasset://textures/particles/"
-- texture, colour, size, how much it glows, particles per second, speed
local LOOKS = {
	lava = { "fire_main.dds", rgb(255, 130, 40), 2.6, 1, 30, 5 },
	rift = { "sparkles_main.dds", rgb(190, 90, 255), 1, 1, 26, 7 },
	ice = { "sparkles_main.dds", rgb(210, 240, 255), 0.6, 0.6, 16, 3 },
	mud = { "smoke_main.dds", rgb(120, 160, 150), 1.6, 0, 12, 3 },
	sand = { "smoke_main.dds", rgb(200, 160, 100), 1.8, 0, 14, 3 },
}

local clouds: { [Player]: { kind: string, emitter: ParticleEmitter } } = {}
local told, toldRun = {}, nil

local function show(player: Player, root: BasePart?, kind: string?)
	local cloud = clouds[player]
	if cloud and (cloud.kind ~= kind or cloud.emitter.Parent == nil) then
		cloud.emitter:Destroy()
		clouds[player], cloud = nil, nil
	end
	if not kind or not root or cloud then
		return
	end
	local look = LOOKS[kind]
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Footing"
	emitter.Texture = PARTICLES .. look[1]
	emitter.Color = ColorSequence.new(look[2])
	emitter.Size = NumberSequence.new(look[3], look[3] * 0.3)
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.LightEmission = look[4]
	emitter.Rate = look[5]
	emitter.Speed = NumberRange.new(look[6] * 0.6, look[6])
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = root
	clouds[player] = { kind = kind, emitter = emitter }
end

local function step()
	local run = Store.get("run")
	if run and run.runId ~= toldRun then
		told, toldRun = {}, run.runId
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local classId = player:GetAttribute("Hero")
		if not run or not root or not classId or player:GetAttribute("HeroDown") then
			show(player, nil, nil)
			continue
		end
		local at = root.Position - run.origin
		local kind = Terrain.at(run.mapId, at.X, at.Z)
		show(player, root, kind)
		if player == Players.LocalPlayer then
			local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
			local speed = Classes.defs[classId].speed * (kind and Terrain.KINDS[kind].speed or 1)
			if humanoid and humanoid.WalkSpeed ~= speed then
				humanoid.WalkSpeed = speed
			end
			if kind and not told[kind] then
				told[kind] = true
				local info = Terrain.KINDS[kind]
				Toast.show(info.text, if info.hurt then Kit.colors.red else Kit.colors.crystal)
				if info.hurt then
					Sound.play("error")
				end
			end
		end
	end
end

function Footing.start()
	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(function(player)
		clouds[player] = nil
	end)
end

return Footing
