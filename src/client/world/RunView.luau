-- Connects the server's run state and events to the 3D views, effects and sound.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local HeroView = require(script.Parent.HeroView)
local MonsterView = require(script.Parent.MonsterView)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Ambience = require(script.Parent.Ambience)

local RunView = {}
local currentRun: number? = nil
local handlers = {}

local function positions(ids)
	local list = {}
	for _, id in ids do
		local position = MonsterView.position(id)
		if position then
			table.insert(list, position)
		end
	end
	return list
end

function handlers.spawn(event)
	MonsterView.spawn(event)
end

function handlers.attack(event, run)
	local from = HeroView.position(event.tower)
	local tower = run.towers[event.tower]
	local targets = positions(event.targets)
	if not from or not tower or #targets == 0 then
		return
	end
	HeroView.attack(event.tower, targets[1])
	Effects.attack(tower.heroId, tower.level, from, targets)
	Sound.play("hit")
end

function handlers.special(event, run)
	local from = HeroView.position(event.tower)
	local tower = run.towers[event.tower]
	if not from or not tower then
		return
	end
	local targets = positions(event.targets)
	HeroView.attack(event.tower, targets[1])
	local def = require(Shared.config.Heroes).defs[tower.heroId]
	Effects.special(def.special.id, from, targets, def.forms[tower.level].range)
	Sound.play("special")
end

function handlers.death(event)
	local monster, position = MonsterView.remove(event.id)
	if not monster then
		return
	end
	Effects.death(position, monster.color, event.boss ~= nil)
	Effects.coins(position, event.coins)
	Sound.play("coin")
end

function handlers.leak(event, run)
	MonsterView.remove(event.id)
	local crystal = Maps.defs[run.mapId].crystal
	Effects.leak(run.origin + Vector3.new(crystal[1], 3, crystal[2]))
	Sound.play("leak")
end

function handlers.place(event)
	-- The new hero arrives with the state push right after this event.
	task.delay(0.15, function()
		local position = HeroView.position(event.tower)
		if position then
			Effects.place(position)
		end
	end)
	Sound.play("place")
end

function handlers.upgrade(event)
	-- The new model arrives with the state push right after this event.
	task.delay(0.15, HeroView.celebrate, event.tower, event.level)
	Sound.play(if event.level == 4 then "evolve" else "upgrade")
end

function handlers.wave(event)
	Sound.play(if event.kind == "normal" then "wave" else "boss")
end

function handlers.cleared()
	Sound.play("reward")
end

function handlers.over(event)
	MonsterView.reset(
		Store.get("run") and Store.get("run").mapId,
		Store.get("run") and Store.get("run").origin
	)
	Sound.play(if event.won then "win" else "lose")
end

function RunView.events(events)
	local run = Store.get("run")
	if not run then
		return
	end
	for _, event in events do
		local handler = handlers[event.t]
		if handler then
			handler(event, run)
		end
	end
end

local function onRun(run)
	if not run then
		if currentRun then
			currentRun = nil
			HeroView.reset()
			MonsterView.reset()
			CameraRig.exit()
			Ambience.apply("Lobby")
		end
		return
	end
	if run.runId ~= currentRun then
		currentRun = run.runId
		HeroView.reset(run.mapId, run.origin)
		MonsterView.reset(run.mapId, run.origin)
		CameraRig.enter(run.origin, run.mapId)
		Ambience.apply(run.mapId)
	end
	HeroView.sync(run)
end

function RunView.start()
	HeroView.start()
	CameraRig.start()
	Store.observe("run", onRun)
	Api.snapshot.OnClientEvent:Connect(function(data)
		if currentRun and typeof(data) == "buffer" then
			MonsterView.applySnapshot(data, currentRun)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local run = Store.get("run")
		if not run then
			return
		end
		if run.phase == "wave" then
			MonsterView.step(math.min(dt, 0.1), run.speed)
		end
		HeroView.step()
	end)
end

return RunView
