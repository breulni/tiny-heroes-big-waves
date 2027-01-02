-- Connects the server's run state and events to the 3D views, effects, camera and sound.
-- Everything about blows and deaths goes through CombatEvents; the rest is handled here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local Relics = require(Shared.config.Relics)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Ambience = require(script.Parent.Ambience)
local Bonds = require(script.Parent.Bonds)
local BossWarnings = require(script.Parent.BossWarnings)
local CameraRig = require(script.Parent.CameraRig)
local CombatEvents = require(script.Parent.CombatEvents)
local Effects = require(script.Parent.Effects)
local FighterView = require(script.Parent.FighterView)
local Gates = require(script.Parent.Gates)
local HeroMark = require(script.Parent.HeroMark)
local HeroView = require(script.Parent.HeroView)
local MonsterMoments = require(script.Parent.MonsterMoments)
local MonsterView = require(script.Parent.MonsterView)
local RuleView = require(script.Parent.RuleView)
local RunMoments = require(script.Parent.RunMoments)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)
local Sound = require(script.Parent.Sound)

local RunView = {}

local SWOOP_TIME = 2.1
local LAST_WAIT = 1.4 -- seconds that a finished run stays in view for the last blow

local currentRun: number? = nil
local bosses = {} -- [monsterId] = true while alive
local handlers = {}

local function mine(userId: number?): boolean
	return userId == Players.LocalPlayer.UserId
end

local function crystalOf(run)
	local crystal = Maps.defs[run.mapId].crystal
	return run.origin + Vector3.new(crystal[1], 0, crystal[2])
end

local function updateMood(run)
	if run.phase == "wave" then
		Sound.mood(if next(bosses) then "boss" else "battle")
	elseif run.phase == "prep" then
		Sound.mood("calm")
	else
		Sound.mood("silent")
	end
end

-- Runs action(target) when the blow of this batch has landed on the monster.
local function onImpact(id, action)
	Effects.after(CombatEvents.wait(id), function()
		local target = MonsterView.target(id)
		if target then
			action(target)
		end
	end)
end

-- What is still known about these monsters.
local function targetsOf(ids: { number }?)
	local list = {}
	for _, id in ids or {} do
		local target = MonsterView.target(id)
		if target then
			table.insert(list, target)
		end
	end
	return list
end

function handlers.spawn(event, run)
	local monster = MonsterView.spawn(event)
	local boss = monster and monster.def.boss
	if not boss then
		return
	end
	bosses[event.id] = true
	updateMood(run)
	-- Someone who joins halfway gets the boss without the entrance.
	if (event.dist or 0) > 1 then
		return
	end
	local final = boss == "final"
	MonsterMoments.bossEntrance(monster.model:GetPivot().Position, monster.color, final)
	MonsterView.act(event.id, "roar", 1.6)
	Sound.play("boss")
	-- At double speed only the final boss is worth the interruption.
	if final or run.speed < 2 then
		CameraRig.swoop(function()
			local alive = MonsterView.get(event.id)
			local at = alive and alive.model:GetPivot().Position
			return at and CFrame.lookAlong(at, alive.look)
		end, monster.height, SWOOP_TIME)
	end
end

handlers.attack = CombatEvents.attack
handlers.special = CombatEvents.special
for _, name in { "blow", "skill", "rain", "down", "saved", "up" } do
	handlers[name] = FighterView[name]
end

function handlers.death(event, run)
	bosses[event.id] = nil
	updateMood(run)
	CombatEvents.death(event)
end

function handlers.leak(event, run)
	bosses[event.id] = nil
	MonsterView.remove(event.id)
	RunMoments.leak(crystalOf(run))
	Sound.play("leak")
end

function handlers.place(event)
	-- The new hero arrives with the state push right after this event.
	task.delay(0.15, HeroView.celebrate, event.tower, 1)
	Sound.play("place")
end

function handlers.upgrade(event)
	-- The new model arrives with the state push right after this event.
	task.delay(0.15, HeroView.celebrate, event.tower, event.level)
	Sound.play(if event.level == 4 then "evolve" else "upgrade")
end

function handlers.wave(event, run)
	if event.kind == "normal" then
		Sound.play("wave")
	end
	Shake.add(0.2, 0.5)
	Sound.mood(if next(bosses) then "boss" else "battle")
	local map = Maps.defs[run.mapId]
	for path in map.paths do
		if not run.openPaths or table.find(run.openPaths, path) then
			MonsterMoments.crawlOut(Gates.position(run, map, path), Color3.fromRGB(255, 110, 50))
		end
	end
end

function handlers.cleared()
	Sound.play("reward")
	Sound.mood("calm")
end

function handlers.over(event, run)
	Sound.mood("silent")
	bosses = {}
	RuleView.reset()
	-- the final blow first, then the curtain
	Effects.after(if event.won then LAST_WAIT else 0, function()
		RunMoments.over(crystalOf(run), event.won)
		Sound.play(if event.won then "win" else "lose")
	end)
	task.delay(LAST_WAIT + 2, function()
		local now = Store.get("run")
		if now and now.runId == run.runId then
			MonsterView.reset(run.mapId, run.origin)
		end
	end)
end

function handlers.overdrive(event, run)
	Sound.play("overdrive")
	Shake.add(0.7, 0.9)
	ScreenFlash.show(Color3.fromRGB(255, 150, 60), 0.8, 0.5)
	HeroView.overdrive(event.duration / run.speed)
end

function handlers.gate(event, run)
	local map = Maps.defs[run.mapId]
	if event.opensIn == 0 then
		Gates.open(run, map, event.path)
		Sound.play("gate_open")
	else
		Gates.warn(run, map, event.path)
		Sound.play("gate_warn")
	end
end

function handlers.relic(event, run)
	local def = Relics.defs[event.id]
	local heroes = {}
	HeroView.each(function(view)
		table.insert(heroes, view.cframe.Position)
	end)
	RunMoments.relic(crystalOf(run), def and def.color or Color3.new(1, 1, 1), heroes)
	Sound.play("relic")
end

function handlers.early(_, run)
	RunMoments.early(crystalOf(run))
	Sound.play("early")
end

function handlers.lastStand(_, run)
	RunMoments.lastStand(crystalOf(run))
	Sound.play("lastStand")
end

function handlers.windup(event, run)
	local seconds = event.time / run.speed
	MonsterView.act(event.id, "windup", seconds)
	BossWarnings.windup(event, run.origin, function()
		local boss = MonsterView.get(event.id)
		return boss and boss.model:GetPivot().Position
	end, seconds)
	Sound.play("windup")
end

local function stun(towers: { number }?, seconds: number, run)
	for _, id in towers or {} do
		HeroView.stun(id, seconds / run.speed)
	end
	if towers and #towers > 0 then
		Sound.play("stun")
	end
end

-- The blow of a line or of spots.
function handlers.strike(event, run)
	MonsterView.act(event.id, "slam", 0.55)
	BossWarnings.strike(event.id)
	Shake.add(0.9, 0.6)
	Sound.play("slam")
	stun(event.towers, event.duration, run)
end

function handlers.ward(event)
	local boss = MonsterView.get(event.id)
	if boss then
		BossWarnings.ward(boss, true)
		MonsterView.act(event.id, "roar", 0.9)
		Sound.play("ward_up")
	end
end

function handlers.wardBreak(event, run)
	local boss = MonsterView.get(event.id)
	if boss then
		BossWarnings.wardBreak(boss)
		MonsterView.act(event.id, "stagger", event.time / run.speed)
	end
end

function handlers.wardFail(event, run)
	local boss = MonsterView.get(event.id)
	if boss then
		BossWarnings.ward(boss, false)
		BossWarnings.wardFail(boss.model:GetPivot().Position)
		MonsterView.act(event.id, "roar", 1)
	end
	stun(event.towers, event.duration, run)
end

function handlers.phase(event)
	local boss = MonsterView.get(event.id)
	if boss then
		MonsterView.act(event.id, "roar", 1.2)
		BossWarnings.phase(boss, event.phase)
	end
end

function handlers.brace(event)
	local monster = MonsterView.get(event.id)
	if monster and not monster.def.boss then
		BossWarnings.raiseWall(monster)
	end
end

function handlers.braceBreak(event)
	onImpact(event.id, function()
		local monster = MonsterView.get(event.id)
		if monster then
			BossWarnings.breakWall(monster, mine(event.user))
		end
	end)
end

function handlers.rooted(event, run)
	RuleView.rooted(event.tower, event.time / run.speed)
end

function handlers.freed(event)
	RuleView.freed(event.tower, event.user ~= nil)
end

function handlers.storm(event)
	RuleView.storm(event.on == true)
end

function handlers.shift(event, run)
	local map = Maps.defs[run.mapId]
	if map.paths[event.from] and map.paths[event.to] then
		local from = Gates.position(run, map, event.from)
		RuleView.shift(from, Gates.position(run, map, event.to), event.time / run.speed)
	end
end

function handlers.slam(event, run)
	local target = MonsterView.target(event.id)
	if not target then
		return
	end
	local spec = target.def.slam
	MonsterView.act(event.id, "slam", 0.55)
	MonsterMoments.slam(target.foot, spec and spec.radius or 17, target.color)
	Sound.play("slam")
	stun(event.towers, event.duration, run)
end

function handlers.summon(event)
	local target = MonsterView.target(event.id)
	if target then
		MonsterView.act(event.id, "roar", 0.8)
		MonsterMoments.summon(target.foot, target.color, target.size)
		Sound.play("horde")
	end
end

function handlers.enrage(event)
	onImpact(event.id, function(target)
		MonsterView.act(event.id, "roar", 0.9)
		MonsterMoments.enrage(target.centre, target.height)
		Sound.play("enrage")
	end)
end

function handlers.revive(event)
	onImpact(event.id, function(target)
		MonsterView.act(event.id, "revive", 0.95)
		MonsterMoments.revive(target.foot, target.height)
		Sound.play("revive")
	end)
end

function handlers.shieldBreak()
	-- the bubble itself breaks when the snapshot says so, see MonsterStatus
	Sound.play("shield")
end

function handlers.split(event)
	onImpact(event.id, function(target)
		MonsterMoments.split(target.centre, target.color, target.size)
	end)
end

function handlers.zap(event)
	local target = MonsterView.target(event.id)
	if target then
		MonsterMoments.zap(target.centre)
		MonsterView.hit(event.id, 1)
		Sound.play("zap")
	end
end

function handlers.burst(event)
	onImpact(event.id, function(target)
		MonsterMoments.burst(target.foot, event.radius)
		Sound.play("burst")
	end)
end

function handlers.execute(event)
	onImpact(event.id, function(target)
		MonsterMoments.execute(target.centre, target.height)
		Sound.play("execute")
	end)
end

function handlers.sunder(event)
	local targets = targetsOf(event.targets)
	if targets[1] then
		Effects.after(CombatEvents.wait(targets[1].id), function()
			Bonds.sunder(targets, mine(event.user))
		end)
	end
end

function handlers.ignite(event, run)
	local source = MonsterView.target(event.id)
	local spot = run.origin + Vector3.new(event.x, 0, event.z)
	local centre = if source then source.centre else spot + Vector3.new(0, 2.5, 0)
	local targets = targetsOf(event.targets)
	Effects.after(CombatEvents.wait(event.id), function()
		Bonds.ignite(centre, event.radius, targets, event.damage, mine(event.user))
	end)
end

function handlers.mark(event)
	local target = MonsterView.target(event.id)
	if target then
		Effects.after(CombatEvents.wait(event.id), function()
			Bonds.mark(target, mine(event.user))
		end)
	end
end

-- Blows first: they decide when the things they cause may be shown.
local FIRST = { spawn = 1, attack = 2, special = 2, blow = 2, skill = 2, rain = 2, zap = 2 }

function RunView.events(events)
	local run = Store.get("run")
	if not run then
		return
	end
	for pass = 1, 3 do
		for _, event in events do
			local handler = handlers[event.t]
			if handler and (FIRST[event.t] or 3) == pass then
				handler(event, run)
			end
		end
	end
end

local function resetViews(run)
	bosses = {}
	CombatEvents.reset()
	Bonds.reset()
	BossWarnings.reset()
	RuleView.reset()
	Gates.reset()
	HeroView.reset(run and run.mapId, run and run.origin)
	MonsterView.reset(run and run.mapId, run and run.origin)
end

local function onRun(run)
	if not run then
		if currentRun then
			currentRun = nil
			resetViews(nil)
			CameraRig.exit()
			Ambience.apply("Lobby")
		end
		return
	end
	if run.runId ~= currentRun then
		currentRun = run.runId
		resetViews(run)
		CameraRig.enter(run.origin, run.mapId, run.wave)
		Ambience.apply(run.mapId)
		updateMood(run)
	end
	CameraRig.widen(run.mapId, run.wave)
	Gates.sync(run)
	HeroView.sync(run)
	RuleView.sync(run)
end

function RunView.start()
	HeroView.start()
	CameraRig.start()
	HeroMark.start()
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
		if run.phase ~= "prep" then
			MonsterView.step(math.min(dt, 0.1), if run.phase == "wave" then run.speed else 0)
		end
		HeroView.step()
	end)
end

return RunView
