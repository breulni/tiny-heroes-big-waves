-- One run, simulated entirely on the server with plain tables. No Roblox instances, so it can be
-- unit tested and balanced outside Studio. RunHost replicates the state and the events.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Monsters = require(Shared.config.Monsters)
local Maps = require(Shared.config.Maps)
local Difficulties = require(Shared.config.Difficulties)
local PathMath = require(Shared.PathMath)
local HeroStats = require(Shared.HeroStats)
local Terrain = require(Shared.Terrain)
local Waves = require(script.Parent.Waves)
local Combat = require(script.Parent.Combat)
local Relics = require(script.Parent.Relics)
local Abilities = require(script.Parent.Abilities)
local Fighters = require(script.Parent.Fighters)
local Bosses = require(script.Parent.Bosses)
local RuleEngine = require(script.Parent.RuleEngine)
local RelicConfig = require(Shared.config.Relics)

local RunSim = {}
RunSim.__index = RunSim

local ENDLESS_MAX_STARS = 150

export type Loadout = {
	team: { string },
	heroes: { [string]: { champion: boolean?, trait: string?, skin: string? } },
	class: string?,
	hero: any?, -- the class with levels, talents and gear worked in, see shared/Build
}

local TARGETING = { first = true, strong = true, fast = true, near = true }

-- rng() returns a number in [0, 1); only the relic offers use it.
function RunSim.new(mapId: string, difficultyId: string, mode: string, rng: (() -> number)?)
	local map = assert(Maps.get(mapId), "unknown map")
	assert(Difficulties.defs[difficultyId], "unknown difficulty")
	assert(mode == "story" or mode == "endless", "unknown mode")
	local self = setmetatable({
		mapId = mapId,
		difficultyId = difficultyId,
		mode = mode,
		totalWaves = if mode == "story" then Waves.total(mapId) else nil,
		time = 0,
		speed = 1,
		phase = "prep",
		wave = 1,
		prepLeft = Balance.FIRST_PREP_TIME,
		coins = 0,
		lives = Balance.LIVES,
		maxLives = Balance.LIVES,
		players = {},
		paidPlayers = 0,
		waveCoinFactor = 1,
		towers = {},
		fighters = {}, -- [userId] = the hero this player is, see Fighters
		clock = 0, -- real seconds; `time` runs with the game speed
		spawn = map.crystal, -- where heroes start and come back
		slots = {},
		monsters = {},
		queue = {},
		queueIndex = 1,
		waveTime = 0,
		nextTowerId = 1,
		nextMonsterId = 1,
		coinRemainder = 0,
		cleared = 0,
		bossKills = 0,
		kills = 0,
		energy = 0,
		overdriveUntil = 0,
		relics = {}, -- [id] = true
		relicList = {}, -- in the order they were won
		relicChoice = nil,
		zapIn = 0,
		wrathAt = 0,
		lastStandUsed = false,
		mercy = 1, -- monster health factor for a player who never won yet
		rng = rng or math.random,
		-- dirty: structure changed, send everything. light: only coins or lives changed.
		events = {},
		dirty = true,
		light = false,
		map = map,
		paths = {},
	}, RunSim)
	for i, points in map.paths do
		self.paths[i] = PathMath.compile(points)
	end
	RuleEngine.prepare(self)
	return self
end

function RunSim:_event(event)
	table.insert(self.events, event)
end

function RunSim:drainEvents()
	local events = self.events
	self.events = {}
	return events
end

-- Players -------------------------------------------------------------------------------------

function RunSim:playerCount()
	local count = 0
	for _, player in self.players do
		if player.present then
			count += 1
		end
	end
	return count
end

function RunSim:isOver()
	return self.phase == "won" or self.phase == "lost"
end

function RunSim:addPlayer(userId: number, name: string, loadout: Loadout)
	local existing = self.players[userId]
	if existing and existing.present then
		return false, "Already in this run."
	end
	if self:isOver() then
		return false, "This run is over."
	end
	if self:playerCount() >= Balance.MAX_PLAYERS_PER_RUN then
		return false, "This run is full."
	end
	if existing then
		existing.present = true
		existing.loadout = loadout
	else
		self.players[userId] = {
			userId = userId,
			name = name,
			loadout = loadout,
			present = true,
			wavesPresent = 0,
			damage = 0,
			bond = 0, -- part of the damage of defenders that came from this hero
			kills = 0,
			placed = 0,
			specials = 0,
			evolved = 0,
		}
	end
	Fighters.join(self, userId, loadout.class, loadout.hero)
	-- Before the first wave everyone brings start coins right away. Later joiners bring them when the next
	-- wave starts, because then the monsters are stronger for them too.
	if self:_beforeFirstWave() then
		self:_payStartCoins()
	end
	self.dirty = true
	return true
end

function RunSim:_beforeFirstWave()
	return self.wave == 1 and self.phase == "prep"
end

-- What the nth player brings: the first the start coins of the map, the others a share of them.
function RunSim:_startCoins(nth)
	local coins = self.map.startCoins
	return if nth == 1 then coins else math.floor(coins * Balance.COOP_COIN_PER_PLAYER)
end

-- Pays once per head count this run has reached, so leaving and rejoining earns nothing.
function RunSim:_payStartCoins()
	while self.paidPlayers < self:playerCount() do
		self.paidPlayers += 1
		self.coins += self:_startCoins(self.paidPlayers)
	end
end

function RunSim:removePlayer(userId: number)
	local player = self.players[userId]
	if player then
		player.present = false
		player.startedWave = false
		Fighters.leave(self, userId)
		-- Someone who leaves before the first wave takes the coins along; what was spent becomes a debt.
		while self:_beforeFirstWave() and self.paidPlayers > math.max(self:playerCount(), 1) do
			self.paidPlayers -= 1
			local brought = self:_startCoins(self.paidPlayers + 1)
			local taken = math.min(self.coins, brought)
			self.coins -= taken
			self.coinRemainder -= brought - taken
		end
		self.dirty = true
	end
end

function RunSim:_present(userId)
	local player = self.players[userId]
	return if player and player.present then player else nil
end

-- A hero belongs to whoever placed it. Once that player is gone the team takes over.
function RunSim:canControl(userId, tower)
	return self:_present(userId) ~= nil and (tower.owner == userId or not self:_present(tower.owner))
end

-- Coins ---------------------------------------------------------------------------------------

function RunSim:_coinFactor()
	return Difficulties.defs[self.difficultyId].coins
		* (1 + Balance.COOP_COIN_PER_PLAYER * (math.max(self:playerCount(), 1) - 1))
end

function RunSim:_earn(amount)
	local exact = amount + self.coinRemainder
	local whole = math.max(math.floor(exact), 0)
	self.coinRemainder = exact - whole
	self.coins += whole
	self.light = true
	return whole
end

-- Player intentions ---------------------------------------------------------------------------

function RunSim:place(userId, heroId, slotIndex)
	local player = self:_present(userId)
	if not player then
		return false, "You are not in this run."
	end
	if self:isOver() then
		return false, "The run is over."
	end
	local def = Heroes.get(heroId)
	if not def or not table.find(player.loadout.team, heroId) or not player.loadout.heroes[heroId] then
		return false, "That defender is not in your team."
	end
	local slot = type(slotIndex) == "number" and self.map.slots[slotIndex] or nil
	if not slot then
		return false, "You can't place a defender there."
	end
	if self.slots[slotIndex] then
		return false, "That spot is taken."
	end
	local owned = player.loadout.heroes[heroId]
	local cost = HeroStats.placeCost(heroId, owned.trait)
	if self.coins < cost then
		return false, "Not enough coins."
	end

	self.coins -= cost
	local tower = {
		id = self.nextTowerId,
		heroId = heroId,
		def = def,
		slot = slotIndex,
		x = slot[1],
		z = slot[2],
		owner = userId,
		ownerName = player.name,
		level = 1,
		targeting = "first",
		stunnedUntil = 0,
		spent = cost,
		trait = owned.trait,
		skin = owned.skin,
		champion = owned.champion == true,
		stats = HeroStats.form(heroId, 1, owned.trait, Terrain.isHigh(self.mapId, slotIndex)),
		timer = 0.3,
		damage = 0,
		-- Half a cooldown at first, so selling and placing again is never faster.
		specialAt = self.time
			+ HeroStats.specialCooldown(heroId, owned.trait) * Relics.cooldownFactor(self) / 2,
	}
	self.nextTowerId += 1
	self.towers[tower.id] = tower
	self.slots[slotIndex] = tower.id
	player.placed += 1
	Relics.refresh(self)
	self.dirty = true
	self:_event({ t = "place", tower = tower.id })
	return true, tower.id
end

function RunSim:_controlled(userId, towerId)
	local tower = type(towerId) == "number" and self.towers[towerId] or nil
	if not tower then
		return nil, "That defender is gone."
	end
	if self:isOver() then
		return nil, "The run is over."
	end
	if not self:canControl(userId, tower) then
		return nil, "That is not your defender."
	end
	return tower
end

function RunSim:upgrade(userId, towerId)
	local tower, message = self:_controlled(userId, towerId)
	if not tower then
		return false, message
	end
	local nextLevel = tower.level + 1
	if nextLevel > Heroes.CHAMPION then
		return false, "Already fully evolved."
	end
	if nextLevel == Heroes.CHAMPION and not tower.champion then
		return false, "Unlock this Champion in the Team screen first."
	end
	local cost = HeroStats.upgradeCost(tower.heroId, tower.trait, nextLevel)
	if self.coins < cost then
		return false, "Not enough coins."
	end
	self.coins -= cost
	tower.level = nextLevel
	tower.spent += cost
	tower.stats = HeroStats.form(tower.heroId, nextLevel, tower.trait, Terrain.isHigh(self.mapId, tower.slot))
	if nextLevel == Heroes.CHAMPION then
		self.players[userId].evolved += 1
	end
	self.dirty = true
	self:_event({ t = "upgrade", tower = tower.id, level = nextLevel })
	return true
end

function RunSim:sell(userId, towerId)
	local tower, message = self:_controlled(userId, towerId)
	if not tower then
		return false, message
	end
	self.towers[tower.id] = nil
	self.slots[tower.slot] = nil
	Relics.refresh(self)
	self.coins += math.floor(tower.spent * Balance.SELL_REFUND)
	self.dirty = true
	self:_event({ t = "sell", tower = tower.id })
	return true
end

function RunSim:_specialUsed(tower)
	tower.specialAt = self.time
		+ HeroStats.specialCooldown(tower.heroId, tower.trait) * Relics.cooldownFactor(self)
	self.dirty = true
end

-- Somebody who fights along cannot see the buttons of the defenders, so they also do it by themselves.
function RunSim:_autoSpecial(tower)
	if self.time < tower.specialAt + Balance.AUTO_SPECIAL_WAIT then
		return
	end
	local power = Balance.AUTO_SPECIAL_POWER
	local targets = Combat.special(self, tower, power, true)
	if targets then
		self:_specialUsed(tower)
		self:_event({ t = "special", tower = tower.id, targets = targets, auto = true, power = power })
	end
end

function RunSim:special(userId, towerId)
	local tower, message = self:_controlled(userId, towerId)
	if not tower then
		return false, message
	end
	if self.time < tower.stunnedUntil then
		return false, "This defender is stunned."
	end
	if tower.rootedUntil then
		return false, "Free this defender first."
	end
	if self.time < tower.specialAt then
		return false, "Not ready yet."
	end
	local targets = Combat.special(self, tower)
	if not targets then
		return false, "No monsters in range."
	end
	self:_specialUsed(tower)
	self.players[userId].specials += 1
	self:_event({ t = "special", tower = tower.id, targets = targets })
	return true
end

-- What a player does with their own hero.
function RunSim:walk(userId, x, z, lookX, lookZ)
	Fighters.report(self, userId, x, z, lookX, lookZ)
end

function RunSim:attack(userId)
	return Fighters.attack(self, userId)
end

function RunSim:skill(userId)
	return Fighters.skill(self, userId)
end

-- Which monster in range this hero prefers.
function RunSim:target(userId, towerId, mode)
	local tower, message = self:_controlled(userId, towerId)
	if not tower then
		return false, message
	end
	if type(mode) ~= "string" or not TARGETING[mode] then
		return false, "Unknown target choice."
	end
	tower.targeting = mode
	self.dirty = true
	return true
end

-- Relics ------------------------------------------------------------------------------------

function RunSim:_offerRelics()
	local options = Relics.offer(self, self.rng)
	if #options > 0 then
		self.relicChoice = { options = options, left = RelicConfig.CHOOSE_TIME, votes = {} }
	end
end

function RunSim:_gainRelic(id)
	self.relics[id] = true
	table.insert(self.relicList, id)
	if id == "WarChest" then
		self:_earn(RelicConfig.defs.WarChest.perWave * self.cleared * self.waveCoinFactor)
	elseif id == "StormTotem" then
		self.zapIn = RelicConfig.defs.StormTotem.every
	end
	Relics.refresh(self)
	self.dirty = true
	self:_event({ t = "relic", id = id })
end

-- Most votes win; a tie goes to the option furthest to the left.
function RunSim:_closeChoice()
	local choice, counts = self.relicChoice, {}
	for userId, index in choice.votes do
		if self:_present(userId) then
			counts[index] = (counts[index] or 0) + 1
		end
	end
	local best = 1
	for index = 1, #choice.options do
		if (counts[index] or 0) > (counts[best] or 0) then
			best = index
		end
	end
	self.relicChoice = nil
	self:_gainRelic(choice.options[best])
end

function RunSim:chooseRelic(userId, index)
	local choice = self.relicChoice
	if not self:_present(userId) then
		return false, "You are not in this run."
	end
	if not choice then
		return false, "There is nothing to choose."
	end
	if type(index) ~= "number" or not choice.options[index] then
		return false, "Pick one of the three."
	end
	choice.votes[userId] = index
	self.dirty = true
	for id, player in self.players do
		if player.present and not choice.votes[id] then
			return true
		end
	end
	self:_closeChoice()
	return true
end

-- Team power-up: every hero attacks faster for a few seconds. Kills charge it, anyone may fire it.
function RunSim:overdrive(userId)
	local player = self.players[userId]
	if not player or not player.present then
		return false, "You are not in this run."
	end
	if self.phase ~= "wave" then
		return false, "Wait for the wave."
	end
	if self.energy < 1 then
		return false, "Not charged yet."
	end
	self.energy = 0
	self.overdriveUntil = self.time + Balance.OVERDRIVE_TIME
	self.dirty = true
	self:_event({ t = "overdrive", duration = Balance.OVERDRIVE_TIME })
	return true
end

function RunSim:_charge(kind)
	if self.time < self.overdriveUntil then
		return
	end
	self.energy = math.min(
		1,
		self.energy + Balance.OVERDRIVE_PER_KILL * Relics.chargeFactor(self) * (if kind then 5 else 1)
	)
	self.light = true
end

-- Coins for calling the wave now instead of waiting. Not before the first wave: then everyone is still building.
function RunSim:earlyBonus()
	if self.phase ~= "prep" or self.wave == 1 or self.relicChoice then
		return 0
	end
	return math.floor(math.max(self.prepLeft or 0, 0) * Balance.EARLY_COINS * (1 + self.wave * 0.1))
end

function RunSim:startWave()
	if self.phase ~= "prep" then
		return false, "The wave is already running."
	end
	if self.relicChoice then
		return false, "Choose a relic first."
	end
	local early = self:earlyBonus()
	if early > 0 then
		self.coins += early
		self:_event({ t = "early", coins = early })
	end
	self:_payStartCoins()
	self.waveCoinFactor = self:_coinFactor()
	for _, player in self.players do
		player.startedWave = player.present
	end
	self.phase = "wave"
	self.prepLeft = nil
	self.queue = Waves.build(self.mapId, self.wave)
	self.queueIndex = 1
	self.waveTime = 0
	self.dirty = true
	RuleEngine.waveStarted(self)
	self:_event({
		t = "wave",
		wave = self.wave,
		kind = Waves.kind(self.mapId, self.wave),
		character = Waves.character(self.mapId, self.wave),
	})
	return true
end

function RunSim:setSpeed(speed)
	if not table.find(Balance.SPEEDS, speed) then
		return false, "Unknown speed."
	end
	self.speed = speed
	self.dirty = true
	return true
end

-- Simulation ----------------------------------------------------------------------------------

function RunSim:_locate(monster)
	monster.x, monster.z = PathMath.at(monster.path, monster.dist)
end

function RunSim:_spawn(entry)
	local def = Monsters[entry.monster]
	local hp = Waves.baseHp(self.mapId, self.difficultyId, self.wave, self:playerCount())
		* self.mercy
		* def.hp
		* (entry.health or 1)
		* Relics.hpFactor(self)
	local monster = {
		id = self.nextMonsterId,
		kind = entry.monster,
		def = def,
		pathIndex = entry.path,
		path = self.paths[entry.path],
		dist = entry.dist or 0,
		hp = hp,
		maxHp = hp,
		armor = def.armor,
		flying = def.flying == true,
		boss = def.boss,
		slow = 0,
		slowUntil = 0,
		heldUntil = 0,
		holdImmuneUntil = 0,
		pullImmuneUntil = 0,
		burn = 0,
		burnUntil = 0,
		pulled = 0,
		sunder = 0,
		sunderUntil = 0,
		mark = 0,
		markUntil = 0,
		shortHoldImmuneUntil = 0,
		strongHoldImmuneUntil = 0,
		strongPullImmuneUntil = 0,
		-- Fixed at spawn together with the health, so the reward always matches the strength.
		coinFactor = self:_coinFactor() * (entry.worth or 1),
	}
	Abilities.prepare(monster, entry.brace)
	Bosses.prepare(self, monster)
	self.nextMonsterId = self.nextMonsterId % 65535 + 1
	self:_locate(monster)
	table.insert(self.monsters, monster)
	self:_event({
		t = "spawn",
		id = monster.id,
		kind = monster.kind,
		path = entry.path,
		dist = entry.dist,
		parent = entry.parent,
	})
	if monster.brace > 0 then
		self:_event({ t = "brace", id = monster.id })
	end
end

-- For modules that Combat itself depends on.
function RunSim:_damage(tower, monster, amount, stats)
	return Combat.damage(self, tower, monster, amount, stats)
end

function RunSim:_kill(monster, tower)
	if Abilities.cheatsDeath(self, monster) then
		return
	end
	monster.gone = true
	self.kills += 1
	self:_charge(monster.boss)
	if monster.boss then
		self.bossKills += 1
	end
	local owner = self.players[tower.owner]
	if owner then
		owner.kills += 1
	end
	local coins = self:_earn(
		(Balance.BOUNTY_BASE + Balance.BOUNTY_PER_WAVE * self.wave)
			* monster.def.bounty
			* monster.coinFactor
			* Relics.coinFactor(self)
	)
	self:_event({ t = "death", id = monster.id, coins = coins, boss = monster.boss })
	Abilities.died(self, monster)
	local ember = RelicConfig.defs.EmberHeart
	if self.relics.EmberHeart and self.time < monster.burnUntil then
		self:_event({ t = "burst", id = monster.id, radius = ember.radius })
		Combat.burst(self, tower, monster, ember.radius, monster.maxHp * ember.share)
	end
end

-- The crystal throws every other monster back along its path.
function RunSim:_pushBack(studs, seconds)
	for _, monster in self.monsters do
		if not monster.gone then
			local share = if monster.boss then 0.4 else 1
			monster.dist = math.max(0, monster.dist - studs * share)
			monster.heldUntil = math.max(monster.heldUntil, self.time + seconds * share)
			self:_locate(monster)
		end
	end
end

function RunSim:_leak(monster)
	monster.gone = true
	monster.hp = 0
	self.lives = math.max(0, self.lives - monster.def.leak)
	self.light = true
	self:_event({ t = "leak", id = monster.id })
	if self.lives <= 0 then
		return
	end
	local wrath = RelicConfig.defs.CrystalWrath
	if self.relics.CrystalWrath and self.time >= self.wrathAt then
		self.wrathAt = self.time + wrath.cooldown
		self:_pushBack(wrath.studs, wrath.hold)
	end
	if
		self.lives <= Balance.LAST_STAND_LIVES
		and not self.lastStandUsed
		and Difficulties.defs[self.difficultyId].lastStand
	then
		self.lastStandUsed = true
		self.energy = 1
		self.dirty = true
		self:_pushBack(Balance.LAST_STAND_STUDS, Balance.LAST_STAND_HOLD)
		self:_event({ t = "lastStand" })
	end
end

function RunSim:_finish(phase)
	RuleEngine.waveOver(self)
	self.phase = phase
	self.monsters = {}
	self.queue = {}
	self.dirty = true
	self:_event({ t = "over", won = phase == "won" })
end

-- opensIn 2: warning that a new gate will break, 0: it opens with the coming wave.
function RunSim:_announceGates()
	for index, wave in self.map.opensAt or {} do
		local opensIn = wave - self.wave
		if opensIn == 0 or opensIn == 2 then
			self:_event({ t = "gate", path = index, opensIn = opensIn })
		end
	end
end

function RunSim:_waveCleared()
	self.cleared = self.wave
	for _, player in self.players do
		-- Only whole waves count, not dropping in just before the end.
		if player.present and player.startedWave then
			player.wavesPresent += 1
			player.creditedWave = self.wave
		end
	end
	self:_event({ t = "cleared", wave = self.wave })
	RuleEngine.waveOver(self)
	if self.totalWaves and self.wave >= self.totalWaves then
		self:_finish("won")
		return
	end
	self:_earn((Balance.WAVE_BONUS_BASE + Balance.WAVE_BONUS_PER_WAVE * self.wave) * self.waveCoinFactor)
	self.wave += 1
	self.phase = "prep"
	self.prepLeft = Balance.PREP_TIME
	self:_announceGates()
	if Relics.isOfferedAfter(self.cleared, self.mode == "endless") then
		self:_offerRelics()
	end
	self.dirty = true
end

function RunSim:_moveMonsters(dt)
	-- A copy: abilities add monsters while this loop runs.
	for _, monster in table.clone(self.monsters) do
		if self.time < monster.burnUntil then
			Combat.damage(self, monster.burnTower, monster, monster.burn * dt, { pierce = 0.5 })
		end
		if monster.hp > 0 then
			Bosses.step(self, monster, dt)
			Abilities.step(self, monster, dt)
		end
		if monster.hp > 0 and self.time >= monster.heldUntil then
			local factor = if self.time < monster.slowUntil then 1 - monster.slow else 1
			monster.dist += monster.def.speed * factor * Abilities.speed(monster) * dt
			if monster.dist >= monster.path.length then
				self:_leak(monster)
			else
				self:_locate(monster)
			end
		end
	end
end

-- Storm Totem: lightning on the monster with the most health.
function RunSim:_zap(dt)
	if not self.relics.StormTotem or #self.monsters == 0 then
		return
	end
	self.zapIn -= dt
	if self.zapIn > 0 then
		return
	end
	local totem, strongest = RelicConfig.defs.StormTotem, nil
	for _, monster in self.monsters do
		if monster.hp > 0 and (not strongest or monster.hp > strongest.hp) then
			strongest = monster
		end
	end
	local _, credited = next(self.towers)
	if strongest and credited then
		self.zapIn = totem.every
		self:_event({ t = "zap", id = strongest.id })
		local share = if strongest.boss then totem.bossShare else totem.share
		Combat.damage(self, credited, strongest, strongest.maxHp * share, { pierce = 1 })
	end
end

function RunSim:_strike(inside, hurt)
	Fighters.strike(self, inside, hurt)
end

function RunSim:_heroes()
	return Fighters.standing(self)
end

function RunSim:_removeGone()
	local alive = {}
	for _, monster in self.monsters do
		if not monster.gone then
			table.insert(alive, monster)
		end
	end
	self.monsters = alive
end

-- dt is real time; the run's speed setting is applied here.
function RunSim:step(dt)
	if self:isOver() then
		return
	end
	Fighters.step(self, dt)
	dt *= self.speed
	self.time += dt
	if self.relicChoice then
		-- Real seconds, whatever the game speed is: people read at one speed.
		self.relicChoice.left -= dt / self.speed
		if self.relicChoice.left <= 0 then
			self:_closeChoice()
		end
		return
	end
	if self.phase == "prep" then
		self.prepLeft -= dt
		if self.prepLeft <= 0 then
			self:startWave()
		end
		return
	end

	self.waveTime += dt
	RuleEngine.step(self, dt)
	while self.queueIndex <= #self.queue and self.queue[self.queueIndex].at <= self.waveTime do
		self:_spawn(self.queue[self.queueIndex])
		self.queueIndex += 1
	end
	self:_moveMonsters(dt)
	self:_zap(dt)
	self:_removeGone()
	if self.lives <= 0 then
		self:_finish("lost")
		return
	end
	local towerDt = if self.time < self.overdriveUntil then dt * Balance.OVERDRIVE_RATE else dt
	-- Fixed order (id) keeps the simulation deterministic.
	for id = 1, self.nextTowerId - 1 do
		local tower = self.towers[id]
		if tower and self.time >= tower.stunnedUntil and not tower.rootedUntil then
			self:_autoSpecial(tower)
			tower.timer -= towerDt
			if tower.timer <= 0 then
				local targets = Combat.attack(self, tower)
				if targets then
					tower.timer = math.max(tower.timer + tower.stats.interval, 0)
					self:_event({ t = "attack", tower = id, targets = targets })
				else
					tower.timer = 0
				end
			end
		end
	end
	self:_removeGone()
	if self.lives <= 0 then
		self:_finish("lost")
	elseif self.queueIndex > #self.queue and #self.monsters == 0 then
		self:_waveCleared()
	end
end

-- Rewards -------------------------------------------------------------------------------------

-- Playing together pays extra per teammate who really took part.
function RunSim:_coopBonus(player)
	local mates = 0
	for _, other in self.players do
		if other ~= player and other.wavesPresent * 2 >= math.max(self.cleared, 1) then
			mates += 1
		end
	end
	return 1 + Balance.COOP_STAR_BONUS * mates
end

-- Stars and tickets for one player. Presence counts, so dropping in for the last wave pays little.
function RunSim:reward(userId)
	local player = self.players[userId]
	local none = { stars = 0, luckyTickets = 0, wavesPresent = 0, share = 0 }
	-- Endless has no finish line, so its reward also counts when leaving halfway.
	if not player or (self.mode == "story" and not self:isOver()) then
		return none
	end
	local present = player.wavesPresent
	if self.mode == "endless" then
		return {
			stars = math.min(math.floor(present * 1.5), ENDLESS_MAX_STARS),
			luckyTickets = 0,
			wavesPresent = present,
			share = 1,
		}
	end
	local difficulty = Difficulties.defs[self.difficultyId]
	-- Longer and later maps pay more, so moving on is always worth it.
	local full = difficulty.stars * self.totalWaves / Balance.STAR_WAVES * (self.map.stars or 1)
	if self.phase == "won" then
		local share = if present == 0
			then 0
			else math.min(1, (present + Balance.FULL_REWARD_JOIN_WAVE - 1) / self.totalWaves)
		return {
			stars = math.floor(full * share * self:_coopBonus(player) + 1e-6),
			luckyTickets = if share >= 0.5 then difficulty.luckyTickets else 0,
			wavesPresent = present,
			share = share,
		}
	end
	return {
		stars = math.floor(
			full * Balance.LOSS_STAR_SHARE * present / self.totalWaves * self:_coopBonus(player) + 1e-6
		),
		luckyTickets = 0,
		wavesPresent = present,
		share = present / self.totalWaves,
	}
end

return RunSim
