-- What the client gets to know about a run, as plain tables. RunHost adds who leads it and where the arena stands.
-- Everything that ends in Left or In is in real seconds, whatever the game speed is.
local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local Waves = require(script.Parent.Waves)

local StateView = {}

-- Seconds and votes in a form the client can show. User ids become text: numbers would make a sparse array.
local function choice(sim)
	local open = sim.relicChoice
	if not open then
		return nil
	end
	local votes = {}
	for userId, index in open.votes do
		votes[tostring(userId)] = index
	end
	return { options = open.options, left = open.left, votes = votes }
end

local function left(sim, untilTime)
	return if untilTime then math.max(0, (untilTime - sim.time) / sim.speed) else 0
end

local function towers(sim)
	local list = {}
	for id, tower in sim.towers do
		list[tostring(id)] = {
			id = id,
			heroId = tower.heroId,
			slot = tower.slot,
			owner = tower.owner,
			ownerName = tower.ownerName,
			level = tower.level,
			spent = tower.spent,
			trait = tower.trait,
			skin = tower.skin,
			champion = tower.champion,
			targeting = tower.targeting,
			stunnedLeft = left(sim, tower.stunnedUntil),
			readyIn = left(sim, tower.specialAt),
			rootedLeft = left(sim, tower.rootedUntil),
			near = tower.near == true,
		}
	end
	return list
end

local function players(sim)
	local list = {}
	for userId, player in sim.players do
		if player.present then
			table.insert(list, { userId = userId, name = player.name, bond = math.floor(player.bond) })
		end
	end
	table.sort(list, function(a, b)
		return a.userId < b.userId
	end)
	return list
end

function StateView.of(sim)
	local isLast = sim.totalWaves ~= nil and sim.wave >= sim.totalWaves
	return {
		mapId = sim.mapId,
		difficultyId = sim.difficultyId,
		mode = sim.mode,
		phase = sim.phase,
		wave = sim.wave,
		totalWaves = sim.totalWaves,
		character = Waves.character(sim.mapId, sim.wave),
		nextCharacter = if isLast then nil else Waves.character(sim.mapId, sim.wave + 1),
		prepLeft = sim.prepLeft,
		coins = sim.coins,
		lives = sim.lives,
		maxLives = sim.maxLives,
		speed = sim.speed,
		energy = sim.energy, -- 0..1, at 1 the overdrive action is ready
		overdriveLeft = left(sim, sim.overdriveUntil),
		relics = table.clone(sim.relicList),
		relicChoice = choice(sim),
		preview = Waves.preview(sim.mapId, sim.wave),
		earlyBonus = sim:earlyBonus(),
		lastStand = sim.lastStandUsed,
		openPaths = Maps.openPaths(sim.mapId, sim.wave),
		rule = sim.rule and sim.rule.id,
		stormLeft = left(sim, sim.stormUntil),
		players = players(sim),
		towers = towers(sim),
	}
end

return StateView
