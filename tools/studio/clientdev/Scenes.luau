-- Studio only: the same four pictures per map before and after a change: build, fight, special attack, final boss.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local client = script.Parent.Parent:WaitForChild("Client")
local Api = require(client.Api)
local Fight = require(client.world.Fight)
local Store = require(client.Store)
local Tour = require(script.Parent.Tour)
local bridge = ReplicatedStorage:WaitForChild("DevBridge")

local Scenes = {}

local TEAM = {
	"BakerBram",
	"FisherFinn",
	"BeeKeeperBea",
	"PiratePip",
	"WizardWisp",
	"BlacksmithBerta",
	"GardenerGwen",
	"DragonPupDodo",
}
local LEVELS = { 4, 3, 3, 2, 2, 3, 2, 3 }

-- dist = where the first monster stands on path 1
local SCENES = {
	SunnyVillage = {
		class = "Warrior",
		wave = 7,
		slots = { 12, 25, 33, 2, 6, 11, 16, 21 },
		dist = 118,
		small = "Blobbin",
		fast = "Scamper",
		big = "Stumpling",
		boss = "KingMossback",
	},
	SunTombs = {
		class = "Ranger",
		wave = 12,
		slots = { 38, 11, 48, 36, 53, 51, 30, 40 },
		dist = 208,
		small = "SandWight",
		fast = "ScarabSwarm",
		big = "TombGuard",
		boss = "Akhemar",
	},
	AbyssGate = {
		class = "Mage",
		wave = 12,
		slots = { 35, 32, 50, 12, 42, 15, 33, 34 },
		dist = 180,
		small = "Voidspawn",
		fast = "RiftStalker",
		big = "Juggernaut",
		boss = "Vorathos",
	},
}

local scene

function Scenes.class(mapId)
	return SCENES[mapId].class
end

-- Starts the map with eight defenders. Also picks the hero that belongs to the scene.
function Scenes.open(mapId: string, difficulty: string?)
	scene = SCENES[mapId]
	Api.request("setClass", { classId = scene.class })
	bridge:InvokeServer("begin", { map = mapId, difficulty = difficulty })
	local began = os.clock()
	repeat
		task.wait(0.2)
	until (Store.get("run") and Store.get("run").mapId == mapId) or os.clock() - began > 8
	task.wait(1)
	bridge:InvokeServer("set", { wave = scene.wave })
	return bridge:InvokeServer("fill", { heroes = TEAM, slots = scene.slots, levels = LEVELS, coins = 420 })
end

local function crowd(count)
	local kinds = {}
	for index = 1, count do
		kinds[index] = if index % 7 == 1 then scene.big elseif index % 3 == 1 then scene.fast else scene.small
	end
	return kinds
end

local function stage(options)
	bridge:InvokeServer("pause", false)
	options.path, options.dist, options.hp = 1, options.dist or scene.dist, options.hp or 30
	return bridge:InvokeServer("stage", options)
end

function Scenes.build()
	stage({ kinds = crowd(12), gap = 5, ahead = 9 })
	task.wait(0.8) -- the client walks into the fight by itself when a wave starts
	Fight.stop()
	task.wait(1)
	bridge:InvokeServer("pause", true)
end

function Scenes.fight()
	stage({ kinds = crowd(12), gap = 4, ahead = 9 })
	Tour.look()
	Fight.press(true)
	task.wait(0.35)
	task.delay(0.6, function()
		bridge:InvokeServer("pause", true)
		Fight.press(false)
	end)
end

function Scenes.special()
	stage({ kinds = crowd(12), gap = 3, ahead = if scene.class == "Warrior" then 5 else 22 })
	Tour.look()
	task.wait(0.3)
	task.spawn(Fight.skill)
	task.wait(if scene.class == "Warrior" then 0.2 else 1.1)
	task.delay(0.8, function()
		bridge:InvokeServer("pause", true)
	end)
end

function Scenes.boss()
	bridge:InvokeServer("set", { wave = Store.get("run").totalWaves })
	stage({ kinds = { scene.boss, scene.small, scene.small, scene.small }, gap = 6, ahead = 16 })
	Tour.look()
	bridge:InvokeServer("slam")
	Fight.press(true)
	task.wait(0.75)
	task.delay(0.6, function()
		bridge:InvokeServer("pause", true)
		Fight.press(false)
	end)
end

-- A full wave on the road, every defender shooting and the hero hitting: what the worst moment costs.
function Scenes.load(seconds: number?)
	stage({ kinds = crowd(30), gap = 3.5, ahead = 9 })
	Tour.look()
	Fight.press(true)
	task.wait(0.5)
	local result = Tour.measure(seconds or 4)
	Fight.press(false)
	bridge:InvokeServer("pause", true)
	return result
end

-- Plays a whole run by itself: eight defenders, the hero runs and strikes, every wave is called at once. `speed` is the
-- clock of the server. Lives are topped up, so a run always reaches the boss: this looks for errors, not for balance.
-- The outcome is in the attribute "Playthrough" of the player.
function Scenes.play(mapId: string, difficulty: string?, speed: number?)
	local player = game:GetService("Players").LocalPlayer
	local function note(text)
		player:SetAttribute("Playthrough", text)
	end
	note("running")
	bridge:InvokeServer("pause", false) -- a scene before this one may have stopped the clock
	Scenes.open(mapId, difficulty)
	bridge:InvokeServer("set", { wave = 1, lives = 20, coins = 600, speed = speed or 3 })
	task.spawn(function()
		local began, slow = os.clock(), 0
		Tour.bot(true, true)
		while os.clock() - began < 600 do
			task.wait(0.5)
			slow = math.max(slow, game:GetService("RunService").Heartbeat:Wait())
			local run, result = Store.get("run"), Store.get("result")
			if result then
				note(
					`{mapId} {difficulty or "Normal"}: {if result.won then "won" else "lost"}, {math.floor(
						os.clock() - began
					)} s, longest frame {math.floor(slow * 1000)} ms`
				)
				Tour.bot(false)
				return
			elseif run then
				Api.request("relic", { index = 1 })
				if run.phase == "prep" then
					Api.request("startWave")
				elseif run.lives < 10 then
					bridge:InvokeServer("set", { lives = 20 })
				end
				if run.phase == "wave" and not Fight.active() then
					Fight.start()
				end
				Api.request("overdrive", {})
			end
		end
		note("timeout")
		Tour.bot(false)
	end)
end

return Scenes
