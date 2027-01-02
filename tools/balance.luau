-- Balance bot: plays full runs with a sensible (not perfect) strategy.
-- lune run tools/balance matrix [shard/shards] [hero class]                       table of power per map, difficulty and team
-- lune run tools/balance run <map> <difficulty> <players> <team> <specials 0|1> <champions 0|1> <speed> <mode> <hp factor> <focus 0|1> <style 1-4> <hero class or ->
-- "Power" is the highest monster health factor the bot still survives: 1 = just enough, 1.3 = 30% spare.
local process = require("@lune/process")
local env = require("./loader").new(".")
local RunSim = env.require(env.Server.run.RunSim)
local Heroes = env.require(env.Shared.config.Heroes)
local HeroStats = env.require(env.Shared.HeroStats)
local PathMath = env.require(env.Shared.PathMath)
local Maps = env.require(env.Shared.config.Maps)
local Difficulties = env.require(env.Shared.config.Difficulties)
local Classes = env.require(env.Shared.config.Classes)
local Build = env.require(env.Shared.Build)
local Items = env.require(env.Shared.config.Items)
local Talents = env.require(env.Shared.config.Talents)
local Training = env.require(env.Server.Training)

-- Length of every road covered inside a circle.
local function coverage(sim, slot, range)
	local covered = {}
	for i, path in sim.paths do
		covered[i] = 0
		for d = 0, path.length, 2 do
			local x, z = PathMath.at(path, d)
			if (x - slot[1]) ^ 2 + (z - slot[2]) ^ 2 <= range * range then
				covered[i] += 2
			end
		end
	end
	return covered
end

-- Ways to spread the heroes; a player finds out which one suits a map. even: low = guard every road equally.
local STYLES = {
	{ even = 20, ahead = 2 },
	{ even = 150, ahead = 1 },
	{ even = 1e6, ahead = 99 },
	{ even = 1e6, ahead = 99, last = true },
}

-- The free slot that adds the most, where a road that is still badly guarded counts for more. Roads whose gate
-- opens within `ahead` waves count too.
local function bestSlot(sim, scores, guarded, style)
	local open = Maps.openPaths(sim.mapId, sim.wave + style.ahead)
	local best, bestScore
	for i, covered in scores do
		if sim.slots[i] then
			continue
		end
		local score = 0
		for _, path in open do
			score += covered[path] / (style.even + guarded[path])
		end
		if not best or score > bestScore or (style.last and score == bestScore) then
			best, bestScore = i, score
		end
	end
	return best
end

-- GROWN=n: a hero with n levels, spent from the first branch on, and rare gear at level 2.
local GROWN = tonumber(process.env.GROWN or "")
local function grown(classId)
	local xp = 0
	for level = 1, GROWN - 1 do
		xp += Build.xpFor(level) or 0
	end
	local data = { items = {}, builds = { [classId] = { xp = xp, talents = {} } } }
	for _, branch in Talents.trees[classId] do
		for _, talent in branch.talents do
			for _ = 1, talent.max do
				Training.learn(data, classId, talent.id)
			end
		end
	end
	for _, id in Items.ORDER do
		local def = Items.defs[id]
		if def.rarity == "rare" and (not def.class or def.class == classId) then
			data.items[id] = 2
			Training.equip(data, classId, def.slot, id)
		end
	end
	return Build.class(data, classId)
end

-- What a player with some sense goes to first: the ward of a boss, or a defender in roots that is not far away.
local RESCUE = 40
local function urgent(sim, fighter)
	for _, monster in sim.monsters do
		if (monster.ward or 0) > 0 then
			return monster, if fighter.class.ranged then 28 else 5
		end
	end
	local best, least = nil, RESCUE
	for _, tower in sim.towers do
		local distance = math.sqrt((tower.x - fighter.x) ^ 2 + (tower.z - fighter.z) ^ 2)
		if tower.rootedUntil and distance < least then
			best, least = tower, distance
		end
	end
	return best, 5
end

-- A player who runs to the monster closest to the crystal, keeps hitting and backs off when it goes wrong. Never
-- steps out of a marked spot, so a real player has it a little easier.
-- LAZY=1: the hero stands near the monsters, but its player never presses a button.
local LAZY = require("@lune/process").env.LAZY ~= nil

local function fight(sim, tick)
	for user, fighter in sim.fighters do
		local front, left
		for _, monster in sim.monsters do
			local todo = monster.path.length - monster.dist
			if not left or todo < left then
				front, left = monster, todo
			end
		end
		local ranged = fighter.class.ranged or fighter.classId == "Ranger"
		if fighter.hp < fighter.maxHp * 0.35 then
			fighter.tired = true
		elseif fighter.hp > fighter.maxHp * 0.8 then
			fighter.tired = false
		end
		local goal, distance = urgent(sim, fighter)
		if goal and not fighter.tired then
			local dx, dz = fighter.x - goal.x, fighter.z - goal.z
			local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
			sim:walk(user, goal.x + dx / far * distance, goal.z + dz / far * distance, -dx, -dz)
			if tick % 10 < 8 and not LAZY and far < math.max(fighter.class.attack.reach, 8) then
				sim:attack(user)
			end
		elseif front and not fighter.tired then
			local dx, dz = fighter.x - front.x, fighter.z - front.z
			local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
			local keep = if ranged then 28 elseif fighter.classId == "Paladin" then 7 else 5
			sim:walk(user, front.x + dx / far * keep, front.z + dz / far * keep, -dx, -dz)
			-- people miss a beat now and then
			if far < fighter.class.attack.reach and tick % 10 < 8 and not LAZY then
				sim:attack(user)
				if #sim.monsters >= 4 then
					sim:skill(user)
				end
			end
		else
			sim:walk(user, sim.spawn[1], sim.spawn[2], 0, 1)
		end
	end
end

local function run(o)
	local mapId, difficulty, players, team = o.map, o.difficulty, o.players or 1, o.team
	local useSpecials, champions, speed = o.specials ~= false, o.champions, o.speed or 1
	local seed = 7
	local sim = RunSim.new(mapId, difficulty, o.mode or "story", function()
		seed = seed * 16807 % 2147483647
		return seed / 2147483647
	end)
	sim.mercy = o.hp or 1 -- only the health of the monsters, a hero does not get stronger with it
	for p = 1, players do
		local heroes = {}
		for _, id in team do
			heroes[id] = { champion = champions or id == "BakerBram" }
		end
		sim:addPlayer(p, "Bot" .. p, {
			team = team,
			heroes = heroes,
			class = o.class,
			hero = if GROWN and o.class then grown(o.class) else nil,
		})
		if not o.class then
			sim.fighters[p] = nil
		end
	end
	sim:setSpeed(speed)
	local best = {}
	for _, id in team do
		local scores = {}
		for i, slot in sim.map.slots do
			scores[i] = coverage(sim, slot, Heroes.defs[id].forms[1].range)
		end
		best[id] = scores
	end
	local guarded = table.create(#sim.paths, 0)
	local real, turn, nextThink, log = 0, 1, 0, {}
	local count = 0
	local waveStart = 0
	while not sim:isOver() and real < 4000 do
		if real >= nextThink then
			nextThink = real + 1.5 -- a human does not act every tick
			local user = turn % players + 1
			-- Alternate: widen the team first, then upgrade the cheapest step available.
			local wantTowers = math.min(4 + math.floor(sim.wave * 0.7) + (players - 1) * 2, #sim.map.slots)
			-- o.focus: evolve one hero first, what the tutorial suggests
			local star
			if o.focus then
				for _, tower in sim.towers do
					if tower.heroId == "BakerBram" and (not star or tower.id < star.id) then
						star = tower
					end
				end
				if star and star.level < 4 then
					wantTowers = 3
				else
					star = nil
				end
			end
			local acted = false
			if count < wantTowers then
				local id = team[(count % #team) + 1]
				if sim.coins >= HeroStats.placeCost(id) then
					local slot = bestSlot(sim, best[id], guarded, STYLES[o.style or 1])
					acted = slot ~= nil and sim:place(user, id, slot)
					if acted then
						for i, covered in best[id][slot] do
							guarded[i] += covered
						end
						count += 1
						turn += 1
					end
				end
			end
			if not acted and count >= math.min(3, wantTowers) then
				local cheapest, cheapestCost
				for _, tower in sim.towers do
					local nextLevel = tower.level + 1
					if star and tower ~= star then
						continue
					end
					if nextLevel <= 3 or (nextLevel == 4 and tower.champion) then
						local cost = HeroStats.upgradeCost(tower.heroId, nil, nextLevel)
						if
							not cheapestCost
							or cost < cheapestCost
							or (cost == cheapestCost and tower.id < cheapest.id)
						then
							cheapest, cheapestCost = tower, cost
						end
					end
				end
				if cheapest and sim.coins >= cheapestCost and count >= wantTowers - 1 then
					sim:upgrade(cheapest.owner, cheapest.id)
				end
			end
			if useSpecials and sim.phase == "wave" then
				if sim.energy >= 1 and #sim.monsters >= 5 then
					sim:overdrive(1)
				end
				for _, tower in sim.towers do
					if sim.time >= tower.specialAt and #sim.monsters >= 3 then
						sim:special(tower.owner, tower.id)
						break
					end
				end
			end
			if sim.relicChoice then
				for p = 1, players do
					sim:chooseRelic(p, 1)
				end
			end
			if sim.phase == "prep" and sim.wave == 1 and count >= 2 then
				sim:startWave()
				waveStart = real
			end
		end
		fight(sim, sim.clock * 10 // 1)
		sim:step(0.1)
		real += 0.1
		for _, e in sim:drainEvents() do
			if e.t == "upgrade" and e.level == 4 then
				table.insert(log, string.format("  evolved in wave %d after %.1f min", sim.wave, real / 60))
			end
			if e.t == "ward" or e.t == "wardBreak" or e.t == "wardFail" then
				table.insert(log, string.format("  %s at %.1f s", e.t, real - waveStart))
			end
			if e.t == "cleared" then
				table.insert(
					log,
					string.format(
						"w%d %.0fs L%d c%d t%d",
						e.wave,
						real - waveStart,
						sim.lives,
						sim.coins,
						count
					)
				)
				waveStart = real
			end
		end
	end
	return sim, real, log
end

local STARTERS = { "BakerBram", "FisherFinn", "BeeKeeperBea", "BlacksmithBerta" }
local FULL = { "BakerBram", "FisherFinn", "BeeKeeperBea", "PiratePip", "WizardWisp" }
local GOLD = { "FisherFinn", "BlacksmithBerta", "PiratePip", "WizardWisp", "DragonPupDodo" }
local MID = { "BakerBram", "FisherFinn", "BeeKeeperBea", "PiratePip", "GardenerGwen" }

local function power(o)
	local most, style = 0, 1
	for index in STYLES do
		o.style = index
		local low, high = 0.2, 4
		for _ = 1, 7 do
			o.hp = math.sqrt(low * high)
			if run(o).phase == "won" then
				low = o.hp
			else
				high = o.hp
			end
		end
		if low > most then
			most, style = low, index
		end
	end
	o.style = style
	return most
end

local function describe(o)
	o.hp = 1
	local sim, real = run(o)
	return string.format("%s wave %d lives %d, %.1f min", sim.phase, sim.wave, sim.lives, real / 60)
end

local a = process.args
if a[1] == "run" then
	local o = {
		map = a[2] or "SunnyVillage",
		difficulty = a[3] or "Normal",
		players = tonumber(a[4] or "1"),
		team = if a[5] and a[5] ~= "-" then string.split(a[5], ",") else STARTERS,
		specials = a[6] ~= "0",
		champions = a[7] == "1",
		speed = tonumber(a[8] or "1"),
		mode = a[9],
		hp = tonumber(a[10] or "1"),
		focus = a[11] == "1",
		style = tonumber(a[12] or "1"),
		class = if Classes.get(a[13]) then a[13] else nil,
	}
	local sim, real, log = run(o)
	print(table.concat(log, "\n"))
	local byHero = {}
	for _, tower in sim.towers do
		byHero[tower.heroId] = (byHero[tower.heroId] or 0) + tower.damage
	end
	for user, fighter in sim.fighters do
		print(
			"hero",
			user,
			fighter.classId,
			math.floor(fighter.damage),
			"bond",
			math.floor(sim.players[user].bond)
		)
	end
	for id, d in byHero do
		print(id, math.floor(d))
	end
	print(sim.phase, "wave", sim.wave, "lives", sim.lives, string.format("%.1f min", real / 60))
else
	local rows = {
		{ "SV Normal starters", { map = "SunnyVillage", difficulty = "Normal", team = STARTERS } },
		{
			"SV Normal starters, no specials",
			{ map = "SunnyVillage", difficulty = "Normal", team = STARTERS, specials = false },
		},
		{
			"SV Normal starters, 1.5x",
			{ map = "SunnyVillage", difficulty = "Normal", team = STARTERS, speed = 1.5 },
		},
		{
			"SV Normal starters, 2 players",
			{ map = "SunnyVillage", difficulty = "Normal", team = STARTERS, players = 2 },
		},
		{
			"SV Normal starters, 4 players",
			{ map = "SunnyVillage", difficulty = "Normal", team = STARTERS, players = 4 },
		},
		{
			"SV Hard starters + champions",
			{ map = "SunnyVillage", difficulty = "Hard", team = STARTERS, champions = true },
		},
		{ "SV Hard full team", { map = "SunnyVillage", difficulty = "Hard", team = FULL, champions = true } },
		{
			"SV Nightmare full team",
			{ map = "SunnyVillage", difficulty = "Nightmare", team = FULL, champions = true },
		},
		{
			"SV Nightmare gold team",
			{ map = "SunnyVillage", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{ "FH Normal starters", { map = "FrozenHarbor", difficulty = "Normal", team = STARTERS } },
		{ "FH Normal mid team", { map = "FrozenHarbor", difficulty = "Normal", team = MID } },
		{ "FH Hard full team", { map = "FrozenHarbor", difficulty = "Hard", team = FULL, champions = true } },
		{
			"FH Nightmare gold team",
			{ map = "FrozenHarbor", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{
			"SC Normal full team",
			{ map = "ShatteredCrown", difficulty = "Normal", team = FULL, champions = true },
		},
		{
			"SC Hard gold team",
			{ map = "ShatteredCrown", difficulty = "Hard", team = GOLD, champions = true },
		},
		{
			"SC Nightmare gold team",
			{ map = "ShatteredCrown", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{
			"BM Normal full team",
			{ map = "BlackMire", difficulty = "Normal", team = FULL, champions = true },
		},
		{
			"BM Hard gold team",
			{ map = "BlackMire", difficulty = "Hard", team = GOLD, champions = true },
		},
		{
			"BM Nightmare gold team",
			{ map = "BlackMire", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{
			"ST Normal full team",
			{ map = "SunTombs", difficulty = "Normal", team = FULL, champions = true },
		},
		{
			"ST Hard gold team",
			{ map = "SunTombs", difficulty = "Hard", team = GOLD, champions = true },
		},
		{
			"ST Nightmare gold team",
			{ map = "SunTombs", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{
			"AG Normal full team",
			{ map = "AbyssGate", difficulty = "Normal", team = FULL, champions = true },
		},
		{
			"AG Hard gold team",
			{ map = "AbyssGate", difficulty = "Hard", team = GOLD, champions = true },
		},
		{
			"AG Nightmare gold team",
			{ map = "AbyssGate", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{ "VP Normal starters", { map = "VolcanoPath", difficulty = "Normal", team = STARTERS } },
		{ "VP Normal mid team", { map = "VolcanoPath", difficulty = "Normal", team = MID } },
		{ "VP Hard full team", { map = "VolcanoPath", difficulty = "Hard", team = FULL, champions = true } },
		{
			"VP Nightmare gold team",
			{ map = "VolcanoPath", difficulty = "Nightmare", team = GOLD, champions = true },
		},
		{
			"VP Nightmare gold, 4 players",
			{ map = "VolcanoPath", difficulty = "Nightmare", team = GOLD, champions = true, players = 4 },
		},
	}
	for _, id in Heroes.ORDER do
		table.insert(rows, {
			"only " .. id,
			{ map = "SunnyVillage", difficulty = "Normal", team = { id }, champions = true },
		})
	end
	local class = if Classes.get(a[3]) then a[3] else nil -- with a hero in every run
	for _, row in rows do
		row[2].class = class
	end
	local shard, shards = string.match(a[2] or "1/1", "(%d+)/(%d+)")
	for i, row in rows do
		if i % tonumber(shards) ~= tonumber(shard) - 1 then
			continue
		end
		print(string.format("%-34s power %.2f   %s", row[1], power(row[2]), describe(row[2])))
	end
end
