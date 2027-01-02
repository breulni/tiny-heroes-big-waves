-- What the rule of a map does on Hard and Nightmare. Numbers and texts: config/Rules.
-- A handler has any of these functions, all with (sim, rule, state): start = a wave begins, step (with dt in game
-- seconds) = every tick of a wave, stop = the wave is over, blow (with the fighter) = a hero strikes by hand.
-- state is a table that starts empty with every wave, except for state.kept, which lasts the whole run.
--   tower.rootedUntil = held by roots until then (game time)
--   tower.sight       = factor on its range, tower.near = a hero lets it see through the storm
--   sim.stormUntil    = end of the storm (game time)
local Shared = game:GetService("ReplicatedStorage").Shared
local Rules = require(Shared.config.Rules)
local Maps = require(Shared.config.Maps)

local RuleEngine = {}

local function within(tower, fighter, reach)
	return (tower.x - fighter.x) ^ 2 + (tower.z - fighter.z) ^ 2 <= reach * reach
end

local function closestHero(sim, tower, reach)
	local best, least
	for _, fighter in sim:_heroes() do
		local distance = (tower.x - fighter.x) ^ 2 + (tower.z - fighter.z) ^ 2
		if within(tower, fighter, reach) and (not least or distance < least) then
			best, least = fighter, distance
		end
	end
	return best
end

local handlers = {}

-- Grasping Roots ------------------------------------------------------------------------------

handlers.roots = {}

local function free(sim, tower, userId)
	tower.rootedUntil, tower.freeing = nil, nil
	sim.dirty = true
	sim:_event({ t = "freed", tower = tower.id, user = userId })
end

-- The defenders that did most, but never one the roots had the last time.
local function grab(sim, rule, kept)
	local list = {}
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and not tower.rootedUntil and not (kept.last and kept.last[id]) then
			table.insert(list, tower)
		end
	end
	table.sort(list, function(a, b)
		return if a.damage ~= b.damage then a.damage > b.damage else a.id < b.id
	end)
	kept.last = {}
	for i = 1, math.min(rule.count, #list) do
		local tower = list[i]
		kept.last[tower.id] = true
		tower.rootedUntil = sim.time + rule.time
		tower.freeing = 0
		sim.dirty = true
		sim:_event({ t = "rooted", tower = tower.id, time = rule.time })
	end
end

function handlers.roots.start(sim, rule, state)
	state.wait = if sim.wave >= rule.fromWave then rule.first else math.huge
end

function handlers.roots.step(sim, rule, state, dt)
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and tower.rootedUntil then
			local hero = closestHero(sim, tower, rule.near)
			-- people stand still in real seconds
			tower.freeing = if hero then tower.freeing + dt / sim.speed else 0
			if hero and tower.freeing >= rule.free - 1e-6 then
				free(sim, tower, hero.owner)
			elseif sim.time >= tower.rootedUntil then
				free(sim, tower)
			end
		end
	end
	state.wait -= dt
	if state.wait <= 0 then
		state.wait = rule.every
		grab(sim, rule, state.kept)
	end
end

function handlers.roots.blow(sim, rule, _, fighter)
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and tower.rootedUntil and within(tower, fighter, rule.reach) then
			free(sim, tower, fighter.owner)
		end
	end
end

function handlers.roots.stop(sim)
	for id = 1, sim.nextTowerId - 1 do
		local tower = sim.towers[id]
		if tower and tower.rootedUntil then
			free(sim, tower)
		end
	end
end

-- Sandstorm -----------------------------------------------------------------------------------

handlers.sandstorm = {}

local function calm(sim)
	for _, tower in sim.towers do
		tower.sight, tower.near = nil, nil
	end
	if sim.stormUntil then
		sim.stormUntil = nil
		sim.dirty = true
		sim:_event({ t = "storm", on = false, time = 0 })
	end
end

function handlers.sandstorm.start(sim, rule, state)
	local due = sim.wave >= rule.fromWave and (sim.wave - rule.fromWave) % rule.every == 0
	state.wait = if due then rule.first else math.huge
end

function handlers.sandstorm.step(sim, rule, state, dt)
	state.wait -= dt
	if state.wait <= 0 then
		state.wait = math.huge
		sim.stormUntil = sim.time + rule.time
		sim.dirty = true
		sim:_event({ t = "storm", on = true, time = rule.time })
	end
	if not sim.stormUntil then
		return
	elseif sim.time >= sim.stormUntil then
		calm(sim)
		return
	end
	for _, tower in sim.towers do
		local near = closestHero(sim, tower, rule.near) ~= nil
		if near ~= tower.near then
			tower.near = near
			sim.dirty = true
		end
		tower.sight = if near then 1 else 1 - rule.blind
	end
end

handlers.sandstorm.stop = calm

-- Shifting Gates ------------------------------------------------------------------------------

handlers.shift = {}

-- The gate most of the rest would come from, and the one that is used least.
local function fromTo(sim)
	local open, counts = Maps.openPaths(sim.mapId, sim.wave), {}
	for i = sim.queueIndex, #sim.queue do
		local path = sim.queue[i].path
		counts[path] = (counts[path] or 0) + 1
	end
	local from, to
	for _, path in open do
		if not from or (counts[path] or 0) > (counts[from] or 0) then
			from = path
		end
	end
	for _, path in open do
		if path ~= from and (not to or (counts[path] or 0) < (counts[to] or 0)) then
			to = path
		end
	end
	return from, to
end

function handlers.shift.start(sim, rule, state)
	-- when the rest of the wave is a half, or two thirds and a third
	state.moments = {}
	local last = 0
	if #Maps.openPaths(sim.mapId, sim.wave) >= 2 then
		for i = 1, rule.times do
			local entry = sim.queue[math.floor(#sim.queue * i / (rule.times + 1)) + 1]
			last = math.max(entry.at, last + rule.warning)
			table.insert(state.moments, last)
		end
	end
end

function handlers.shift.step(sim, rule, state)
	local pending = state.pending
	if pending and sim.waveTime >= pending.at then
		state.pending = nil
		for i = sim.queueIndex, #sim.queue do
			sim.queue[i].path = pending.to
		end
	end
	local moment = state.moments[1]
	if moment and not state.pending and sim.waveTime >= moment - rule.warning then
		table.remove(state.moments, 1)
		if sim.queueIndex > #sim.queue then
			return -- nobody left to send another way
		end
		local from, to = fromTo(sim)
		-- never sooner than announced, also when the speed or a hitch put them close together
		state.pending = { at = sim.waveTime + rule.warning, to = to }
		sim:_event({ t = "shift", from = from, to = to, time = rule.warning })
	end
end

-- Hooks ---------------------------------------------------------------------------------------

function RuleEngine.prepare(sim)
	sim.rule = if sim.mode == "story" then Rules.of(sim.mapId, sim.difficultyId) else nil
	sim.ruleState = { kept = {} }
end

local function call(sim, hook, extra)
	local rule = sim.rule
	local handler = rule and handlers[rule.id][hook]
	if handler then
		handler(sim, rule, sim.ruleState, extra)
	end
end

function RuleEngine.waveStarted(sim)
	sim.ruleState = { kept = sim.ruleState.kept }
	call(sim, "start")
end

function RuleEngine.step(sim, dt)
	call(sim, "step", dt)
end

function RuleEngine.waveOver(sim)
	call(sim, "stop")
end

function RuleEngine.blow(sim, fighter)
	call(sim, "blow", fighter)
end

return RuleEngine
