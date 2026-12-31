-- Hills, lava, ice and mud: where they may lie and what they do.
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Maps = require(Shared.config.Maps)
local Heroes = require(Shared.config.Heroes)
local Classes = require(Shared.config.Classes)
local HeroStats = require(Shared.HeroStats)
local Terrain = require(Shared.Terrain)
local RunSim = require(Server.run.RunSim)
local Layout = require(Server.world.Layout)

local function newRun(mapId, class)
	local sim = RunSim.new(mapId, "Normal", "story", function()
		return 0
	end)
	local team = { "FisherFinn", "BlacksmithBerta" }
	sim:addPlayer(1, "A", { team = team, heroes = { FisherFinn = {}, BlacksmithBerta = {} }, class = class })
	sim:startWave()
	sim.queue = { { at = 1e9, monster = "Blobbin", path = 1 } }
	return sim, sim.fighters[1]
end

local function stand(fighter, x, z)
	fighter.x, fighter.z, fighter.toX, fighter.toZ = x, z, x, z
end

return function(t)
	local expect = t.expect
	t.test("every hill has a spot on top, stays off the road and leaves room for its slope", function()
		for _, id in Maps.ORDER do
			local map = Maps.defs[id]
			expect.truthy(#map.hills >= 4, id)
			local layout = Layout.new(map)
			for _, hill in map.hills do
				local where = `{id} {hill[1]},{hill[2]}`
				local index
				for i, slot in map.slots do
					local distance = math.sqrt((slot[1] - hill[1]) ^ 2 + (slot[2] - hill[2]) ^ 2)
					if distance == 0 then
						index = i
					else
						expect.truthy(distance > Terrain.TOP + 3.3, where .. " touches a spot")
					end
				end
				expect.truthy(index and Terrain.isHigh(id, index), where)
				expect.truthy(
					layout:pathDistance(hill[1], hill[2]) > Terrain.TOP + 4.5,
					where .. " on the road"
				)
				local dx, dz = math.cos(math.rad(hill[3])), math.sin(math.rad(hill[3]))
				local foot = Terrain.TOP + Terrain.SLOPE
				local fx, fz = hill[1] + dx * foot, hill[2] + dz * foot
				expect.truthy(layout:slotDistance(fx, fz) > 4.7, where .. " slope into a spot")
				local halfX, halfZ = Maps.half(id)
				expect.truthy(
					math.abs(fx) < halfX + 2 and math.abs(fz) < halfZ + 2,
					where .. " slope outside"
				)
				expect.near(Terrain.height(id, hill[1], hill[2]), hill[4])
				expect.near(
					Terrain.height(
						id,
						hill[1] + dx * (foot + Terrain.TOP) / 2,
						hill[2] + dz * (foot + Terrain.TOP) / 2
					),
					hill[4] / 2,
					0.01
				)
				expect.equal(Terrain.height(id, hill[1] - dx * 6, hill[2] - dz * 6), 0, "a cliff behind")
			end
		end
	end)
	t.test("a hill gives range, except to somebody with a hammer", function()
		local base = Heroes.defs.FisherFinn.forms[1].range
		expect.near(HeroStats.form("FisherFinn", 1, nil, true).range, base * Terrain.RANGE)
		expect.equal(HeroStats.form("FisherFinn", 1).range, base)
		expect.equal(
			HeroStats.form("BlacksmithBerta", 1, nil, true).range,
			Heroes.defs.BlacksmithBerta.forms[1].range
		)
		local sim = newRun("SunnyVillage")
		sim.coins = 1e5
		local index
		for i in sim.map.slots do
			index = if Terrain.isHigh("SunnyVillage", i) then i else index
		end
		local _, id = sim:place(1, "FisherFinn", index)
		expect.near(sim.towers[id].stats.range, base * Terrain.RANGE)
		sim:upgrade(1, id)
		expect.near(
			sim.towers[id].stats.range,
			Heroes.defs.FisherFinn.forms[2].range * Terrain.RANGE,
			1e-6,
			"kept after an upgrade"
		)
	end)
	t.test("an archer on a hill shoots further, a warrior does not", function()
		for class, far in { Ranger = true, Warrior = false } do
			local sim, fighter = newRun("SunnyVillage", class)
			local hill = Maps.defs.SunnyVillage.hills[1]
			local reach = Classes.defs[class].attack.reach
			sim:_spawn({ monster = "Blobbin", path = 1, dist = 50 })
			local m = sim.monsters[1]
			m.hp, m.maxHp, m.x, m.z = 1e6, 1e6, hill[1] - reach * 1.1, hill[2]
			stand(fighter, hill[1], hill[2])
			sim:attack(1)
			expect.equal(m.hp < 1e6, far, class)
		end
	end)
	t.test("lava hurts, the road over it does not, ice is fast and mud is slow", function()
		local sim, fighter = newRun("VolcanoPath")
		local lava
		for z = -40, 40 do
			for x = -70, -45 do
				if Terrain.at("VolcanoPath", x, z) == "lava" then
					lava = { x, z }
				end
			end
		end
		stand(fighter, lava[1], lava[2])
		sim:step(0.1)
		expect.truthy(fighter.hp < fighter.maxHp)
		expect.equal(Terrain.at("VolcanoPath", -56.5, -20), nil, "bridge")
		local function after(mapId, x, z)
			local s, f = newRun(mapId)
			stand(f, x, z)
			f.toX = x + 60
			s:step(0.1)
			return f.x - x
		end
		local ice, mud = Maps.defs.FrozenHarbor.zones[2], Maps.defs.BlackMire.zones[1]
		local plain = after("SunnyVillage", 0, -5)
		expect.near(after("FrozenHarbor", ice[2], ice[3]), plain * Terrain.KINDS.ice.speed, 0.01)
		expect.near(after("BlackMire", mud[2], mud[3]), plain * Terrain.KINDS.mud.speed, 0.01)
	end)
	t.test("nobody appears in lava, and no spot lies outside the field", function()
		for id, spot in { VolcanoPath = { 72, 8 }, AbyssGate = { 14, 46 }, BlackMire = { 70, 24 } } do
			for _, step in { { 0, 0 }, { 4, 4 }, { -4, 4 }, { 4, -4 }, { -4, -4 } } do
				local kind = Terrain.at(id, spot[1] + step[1], spot[2] + step[2])
				expect.falsy(kind and Terrain.KINDS[kind].hurt, id)
			end
		end
	end)
end
