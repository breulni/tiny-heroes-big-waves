-- Client entry point: feeds server pushes into the Store and starts every screen and view.
local Store = require(script.Parent.Store)
local Api = require(script.Parent.Api)
local RunView = require(script.Parent.world.RunView)

-- The server sends seconds left; the UI wants a moment on this device's clock and numeric tower ids.
local function localRun(run)
	if not run then
		return nil
	end
	local now, towers = os.clock(), {}
	for _, tower in run.towers do
		tower.readyAt = now + tower.readyIn
		tower.stunnedUntil = now + (tower.stunnedLeft or 0)
		tower.rootedUntil = now + (tower.rootedLeft or 0)
		towers[tower.id] = tower
	end
	run.towers = towers
	run.overdriveUntil = now + (run.overdriveLeft or 0)
	run.stormUntil = now + (run.stormLeft or 0)
	run.prepEnds = now + (run.prepLeft or 0) / (run.speed or 1)
	if run.relicChoice then
		run.relicChoice.endsAt = now + run.relicChoice.left
	end
	return run
end

-- Roots and sandstorms start and end between two full pushes; the events keep the run table up to date. Their
-- times are game seconds, like every duration in an event.
local function applyEvents(run, events)
	local speed = run.speed or 1
	for _, event in events do
		if event.t == "rooted" or event.t == "freed" then
			local tower = run.towers[event.tower]
			if tower then
				tower.rootedUntil = if event.t == "rooted" then os.clock() + (event.time or 14) / speed else 0
			end
		elseif event.t == "storm" then
			run.stormUntil = if event.on then os.clock() + (event.time or 0) / speed else 0
		end
	end
end

local waiting = {}
local started = false
local function onPush(channel, data)
	if channel == "run" then
		Store.set("run", localRun(data))
	elseif channel == "runDelta" then
		local run = Store.get("run")
		if run then
			run = table.clone(run)
			run.coins, run.lives, run.energy = data.coins, data.lives, data.energy
			Store.set("run", run)
		end
	elseif channel == "events" then
		local run = Store.get("run")
		if run then
			applyEvents(run, data)
		end
		RunView.events(data)
		Store.set("events", data) -- the screens listen here
	else
		Store.set(channel, data)
	end
end
Api.push.OnClientEvent:Connect(function(channel, data)
	if started then
		onPush(channel, data)
	else
		table.insert(waiting, { channel, data })
	end
end)

require(script.Parent.world.Sound).start()
RunView.start()
require(script.Parent.world.Fight).init()
require(script.Parent.world.Footing).start()
require(script.Parent.world.Ambience).apply("Lobby")
require(script.Parent.world.LobbyView).start()
require(script.Parent.world.Detail).start()
for _, name in
	{
		"Hud",
		"TowerPanel",
		"ResultScreen",
		"Tutorial",
		"SoundToggle",
		"PlayerListGuard",
		"LobbyMenu",
		"PlayScreen",
		"NewLooks",
		"WardrobeScreen",
		"HeroScreen",
		"HeroPick",
		"TeamScreen",
		"SummonScreen",
		"ShopScreen",
		"DailyScreen",
		"PassScreen",
		"EndlessScreen",
	}
do
	-- One broken screen should not take the others down.
	local ok, err = pcall(function()
		require(script.Parent.ui[name]).start()
	end)
	if not ok then
		warn("Screen", name, "failed to start:", err)
	end
end

started = true
for _, item in waiting do
	onPush(item[1], item[2])
end
waiting = {}
