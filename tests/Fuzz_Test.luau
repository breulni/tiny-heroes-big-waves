-- Random players doing random things, including nonsense, for whole runs. Checks the rules that must always hold.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local RunSim = require(Server.run.RunSim)
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Maps = require(Shared.config.Maps)
local Classes = require(Shared.config.Classes)
local Difficulties = require(Shared.config.Difficulties)

-- Own generator, because Random does not exist outside Roblox and the runs must be repeatable.
local function generator(seed)
	local state = seed
	local random = {}
	function random:NextNumber()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
	function random:NextInteger(low, high)
		return low + math.floor(self:NextNumber() * (high - low + 1))
	end
	return random
end

local NONSENSE = { 0, -1, 1.5, 0 / 0, math.huge, 1e300, "1", true, {} }

local function loadout(random)
	local heroes, team = {}, {}
	for _, id in Heroes.ORDER do
		heroes[id] = { champion = random:NextNumber() < 0.6 }
		if #team < 6 and random:NextNumber() < 0.7 then
			table.insert(team, id)
		end
	end
	return { team = team, heroes = heroes, class = Classes.ORDER[random:NextInteger(1, #Classes.ORDER)] }
end

local function act(sim, random)
	local user = random:NextInteger(1, 6)
	local roll = random:NextNumber()
	local nonsense = NONSENSE[random:NextInteger(1, #NONSENSE)]
	local anyTower = random:NextInteger(1, math.max(sim.nextTowerId, 2))
	if roll < 0.05 then
		sim:addPlayer(user, "P" .. user, loadout(random))
	elseif roll < 0.09 then
		sim:removePlayer(user)
	elseif roll < 0.4 then
		sim:place(user, Heroes.ORDER[random:NextInteger(1, 8)], random:NextInteger(1, #sim.map.slots))
	elseif roll < 0.6 then
		sim:upgrade(user, anyTower)
	elseif roll < 0.64 then
		sim:sell(user, anyTower)
	elseif roll < 0.85 then
		sim:special(user, anyTower)
	elseif roll < 0.88 then
		sim:chooseRelic(user, random:NextInteger(1, 3))
	elseif roll < 0.9 then
		sim:skill(user)
	elseif roll < 0.92 then
		sim:walk(user, random:NextNumber() * 200 - 100, random:NextNumber() * 200 - 100, 1, 0)
		sim:attack(user)
	elseif roll < 0.93 then
		sim:attack(user)
	elseif roll < 0.95 then
		sim:startWave()
	else
		assert(not sim:place(user, nonsense, 1), "nonsense hero accepted")
		assert(
			not sim:place(user, "BakerBram", if nonsense == 1 then 0 else nonsense),
			"nonsense slot accepted"
		)
		assert(not sim:upgrade(user, nonsense), "nonsense tower accepted")
		assert(not sim:target(user, anyTower, nonsense), "nonsense target accepted")
		sim:walk(user, nonsense, nonsense, nonsense, nonsense)
		assert(nonsense == 1.5 or not sim:setSpeed(nonsense), "nonsense speed accepted")
	end
end

local function verify(sim)
	assert(sim.coins >= 0 and sim.coins % 1 == 0, "coins " .. sim.coins)
	assert(sim.lives >= 0 and sim.lives <= Balance.LIVES, "lives " .. sim.lives)
	assert(sim:playerCount() <= Balance.MAX_PLAYERS_PER_RUN, "too many players")
	for slot, id in sim.slots do
		assert(sim.towers[id] and sim.towers[id].slot == slot, "slot table broken")
	end
	local damage, bond = 0, 0
	for _, player in sim.players do
		damage += player.damage
		bond += player.bond
	end
	assert(bond >= 0 and bond <= damage + 1e-3, `bond {bond} of {damage}`)
	for _, tower in sim.towers do
		assert(not tower.rootedUntil or (sim.rule and sim.phase == "wave"), "rooted without a reason")
	end
	assert(not sim.stormUntil or sim.phase == "wave", "a storm while building")
	for _, monster in sim.monsters do
		assert((monster.ward or 0) >= 0 and monster.brace >= 0, "broken shield")
		assert(monster.hp > 0 and monster.hp <= monster.maxHp, "monster health " .. monster.hp)
		assert(
			monster.dist >= 0 and monster.dist <= monster.path.length,
			`monster off the path: {monster.kind} {monster.dist} of {monster.path.length} {sim.mapId} {sim.phase}`
		)
	end
end

return function(t)
	t.test("random play never breaks the rules and every run ends", function()
		for seed = 1, 21 do
			local random = generator(seed)
			local mode = if seed % 4 == 0 then "endless" else "story"
			local sim = RunSim.new(
				Maps.ORDER[seed % #Maps.ORDER + 1],
				if mode == "endless" then "Normal" else Difficulties.ORDER[seed % #Difficulties.ORDER + 1],
				mode
			)
			sim:addPlayer(1, "P1", loadout(random))
			local ticks = 0
			while not sim:isOver() and ticks < 60000 do
				ticks += 1
				if random:NextNumber() < 0.12 then
					act(sim, random)
				end
				sim:step(Balance.TICK)
				sim:drainEvents()
				if ticks % 10 == 0 then
					verify(sim)
				end
			end
			t.expect.truthy(sim:isOver())
			for user = 1, 6 do
				local reward = sim:reward(user)
				assert(
					reward.stars >= 0 and reward.stars <= 250 and reward.stars % 1 == 0,
					`stars {reward.stars} {seed} {sim.mapId} {sim.difficultyId} {mode} wave {sim.wave} {sim.phase} user {user}`
				)
			end
		end
	end)
end
