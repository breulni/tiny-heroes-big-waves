-- Studio only helper for visual checks: ServerStorage.Dev:Invoke("start", {...}) and friends.
-- Lives outside the Rojo project on purpose, so it can never end up in the published place.
if not game:GetService("RunService"):IsStudio() then
	return
end
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)
local PathMath = require(Shared.PathMath)
local RunHost = require(ServerScriptService.Server.run.RunHost)
local Profiles = require(ServerScriptService.Server.Profiles)

local hooks = {}

function hooks.unlock(player)
	local data = Profiles.get(player)
	for _, heroId in Heroes.ORDER do
		data.heroes[heroId] = data.heroes[heroId] or { copies = 3 }
		data.heroes[heroId].champion = true
	end
	for _, mapId in Maps.ORDER do
		data.wins[mapId] = data.wins[mapId] or {}
		for difficultyId in Difficulties.defs do
			data.wins[mapId][difficultyId] = true
		end
	end
	data.stars = 5000
	Profiles.changed(player)
	return "unlocked"
end

-- Statistics decide which looks are earned.
function hooks.stats(player, values)
	local data = Profiles.get(player)
	for key, value in values do
		data.stats[key] = value
	end
	Profiles.changed(player)
end

-- Levels, talents and gear: { builds = {...}, items = {...} }
function hooks.train(player, values)
	local data = Profiles.get(player)
	for key, value in values do
		data[key] = value
	end
	Profiles.changed(player)
end

-- Shows the shop as players in unrestricted regions see it.
function hooks.policy(player, restricted)
	local _, flags = Profiles.get(player)
	flags.randomItemsRestricted = restricted
	Profiles.changed(player)
end

function hooks.team(player, team)
	Profiles.get(player).team = team
	Profiles.changed(player)
end

-- Puts one hero per entry in the given slots, for free.
function hooks.fill(player, options)
	local sim = RunHost.of(player.UserId).sim
	local out = {}
	for index, heroId in options.heroes do
		local member = sim.players[player.UserId]
		if not table.find(member.loadout.team, heroId) then
			table.insert(member.loadout.team, heroId)
		end
		member.loadout.heroes[heroId] = member.loadout.heroes[heroId] or {}
		member.loadout.heroes[heroId].champion = true
		sim.coins = 1e6
		local ok, id = sim:place(player.UserId, heroId, options.slots[index])
		if ok then
			for _ = 2, options.levels and options.levels[index] or options.level or 1 do
				sim:upgrade(player.UserId, id)
			end
		end
		table.insert(out, `{heroId}:{ok}:{id}`)
	end
	sim.coins = options.coins or 500
	sim.dirty = true
	return table.concat(out, " ")
end

function hooks.set(player, values)
	local sim = RunHost.of(player.UserId).sim
	for key, value in values do
		sim[key] = value
	end
	sim.dirty = true
end

-- A fixed scene for pictures that can be compared before and after a change: monsters on the same spot of the road,
-- the hero in front of them. { path, dist, kinds = { id, ... }, gap, hp = factor, ahead = studs the hero stands further }
function hooks.stage(player, options)
	local sim = RunHost.of(player.UserId).sim
	sim.phase, sim.prepLeft = "wave", nil
	sim.queue, sim.queueIndex, sim.monsters = { { monster = options.kinds[1], path = 1, at = 1e6 } }, 1, {}
	sim.waveTime, sim.lives = 0, 20
	local path = sim.paths[options.path or 1]
	for index, kind in options.kinds do
		sim:_spawn({
			monster = kind,
			path = options.path or 1,
			dist = math.max(0, options.dist - (index - 1) * (options.gap or 3)),
		})
		local monster = sim.monsters[#sim.monsters]
		monster.hp *= options.hp or 1
		monster.maxHp = monster.hp
	end
	for _, fighter in sim.fighters do
		fighter.skillAt, fighter.hp, fighter.downLeft = 0, fighter.maxHp, 0
	end
	sim.dirty = true
	local x, z = PathMath.at(path, math.min(path.length, options.dist + (options.ahead or 9)))
	local origin = RunHost.of(player.UserId).origin
	local toX, toZ = PathMath.at(path, options.dist)
	local at = origin + Vector3.new(x, 3.5, z)
	player.Character:PivotTo(CFrame.lookAt(at, origin + Vector3.new(toX, 3.5, toZ)))
	return `{#sim.monsters} monsters, hero at {math.floor(x)}, {math.floor(z)}`
end

-- The next final or mini boss slams now.
function hooks.slam(player)
	for _, monster in RunHost.of(player.UserId).sim.monsters do
		if monster.slamIn then
			monster.slamIn = 1.2
		elseif monster.attackIn then
			monster.attackIn = 0
		end
	end
end

-- Stops or resumes the clock of the fight, so a scene waits while pictures are taken.
function hooks.pause(player, on)
	local sim = RunHost.of(player.UserId).sim
	sim.step = if on then function() end else nil
end

-- Leaves the current run and starts one on the given map: { map, difficulty }
function hooks.begin(player, options)
	if RunHost.of(player.UserId) then
		RunHost.leave(player)
	end
	local party = {
		id = 900 + math.random(99),
		leader = player.UserId,
		mapId = options.map,
		difficultyId = options.difficulty or "Normal",
		mode = "story",
		members = { { userId = player.UserId, name = player.Name } },
		max = 4,
	}
	RunHost.start(party)
	return RunHost.of(player.UserId) ~= nil
end

function hooks.specials(player)
	local sim = RunHost.of(player.UserId).sim
	local out = {}
	for id, tower in sim.towers do
		tower.specialAt = 0
		local ok, message = sim:special(player.UserId, id)
		table.insert(out, `{tower.heroId}:{ok}{message or ""}`)
	end
	return table.concat(out, " ")
end

function hooks.info(player)
	local run = RunHost.of(player.UserId)
	if not run then
		return "no run"
	end
	local sim, damage = run.sim, {}
	for _, tower in sim.towers do
		table.insert(damage, `{tower.heroId}@{tower.slot} L{tower.level} dmg {math.floor(tower.damage)}`)
	end
	return `{sim.mapId} {sim.difficultyId} {sim.mode} {sim.phase} wave {sim.wave} coins {sim.coins} lives {sim.lives} monsters {#sim.monsters} time {math.floor(
		sim.time
	)}\n` .. table.concat(damage, "\n")
end

local dev = Instance.new("BindableFunction")
dev.Name = "Dev"
dev.OnInvoke = function(name, payload)
	return hooks[name](Players:GetPlayers()[1], payload)
end
dev.Parent = game:GetService("ServerStorage")

-- The same hooks for test scripts that run on the client.
local bridge = Instance.new("RemoteFunction")
bridge.Name = "DevBridge"
bridge.OnServerInvoke = function(player, name, payload)
	return hooks[name](player, payload)
end
bridge.Parent = game:GetService("ReplicatedStorage")
