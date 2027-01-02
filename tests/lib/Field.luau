-- A small battlefield for the unit tests: a run with an open wave, and monsters that stand where the test puts them.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local RunSim = require(Server.run.RunSim)
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)

local Field = {}

function Field.loadout(class)
	local heroes = {}
	for _, id in Heroes.ORDER do
		heroes[id] = { champion = true }
	end
	return { team = table.clone(Heroes.ORDER), heroes = heroes, class = class }
end

-- classes = one per player; a player without a class gets no hero at all.
function Field.new(o)
	o = o or {}
	local sim = RunSim.new(o.map or "SunnyVillage", o.difficulty or "Normal", o.mode or "story", function()
		return 0
	end)
	for i, class in o.classes or {} do
		sim:addPlayer(i, "P" .. i, Field.loadout(class))
	end
	sim.coins = 1e6
	return sim
end

-- Opens the current wave without its own monsters. It never ends by itself.
function Field.open(sim)
	sim:startWave()
	sim.queue = { { at = 1e9, monster = "Blobbin", path = 1 } }
	sim.queueIndex = 1
	sim:drainEvents()
	return sim
end

-- A monster that stands still. x, z = nil leaves it on the road at 50 studs.
function Field.monster(sim, kind, x, z, hp)
	sim:_spawn({ monster = kind or "Blobbin", path = 1, dist = 50 })
	local new = sim.monsters[#sim.monsters]
	new.def = table.clone(new.def)
	new.def.speed = 0
	new.armor, new.shield = 0, 0
	new.hp, new.maxHp = hp or 1e6, hp or 1e6
	if x then
		new.x, new.z = x, z
	end
	sim._locate = function() end -- stays where it is put, also when something pulls
	return new
end

-- A defender wherever the test wants it.
function Field.tower(sim, user, heroId, slot, x, z)
	local ok, id = sim:place(user, heroId, slot)
	assert(ok, id)
	local tower = sim.towers[id]
	if x then
		tower.x, tower.z = x, z
	end
	return tower
end

function Field.put(sim, user, x, z)
	local fighter = sim.fighters[user]
	fighter.x, fighter.z, fighter.toX, fighter.toZ = x, z, x, z
	fighter.autoAt = 1e9 -- it only attacks when the test says so
	return fighter
end

function Field.run(sim, seconds)
	for _ = 1, math.floor(seconds / Balance.TICK + 0.5) do
		sim:step(Balance.TICK)
	end
end

-- Three blows in a row, so the last one is the heavy one.
function Field.combo(sim, user)
	local wait = sim.fighters[user].class.attack.interval
	for i = 1, 3 do
		assert(sim:attack(user))
		if i < 3 then
			Field.run(sim, wait + 0.05)
		end
	end
end

-- Takes all waiting events and returns those of one kind. rest = the other ones.
function Field.events(sim, kind)
	local list = {}
	for _, event in sim:drainEvents() do
		if event.t == kind then
			table.insert(list, event)
		end
	end
	return list
end

return Field
