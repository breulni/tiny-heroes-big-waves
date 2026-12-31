-- How far does a new player get with only the hero, before the first defender stands? lune run tools/firstwave
local env = require("./loader").new(".")
local RunSim = env.require(env.Server.run.RunSim)
local Classes = env.require(env.Shared.config.Classes)
for _, class in Classes.ORDER do
	for _, plays in { true, false } do
		local sim = RunSim.new("SunnyVillage", "Normal", "story", function()
			return 0.5
		end)
		sim.mercy = 1
		sim:addPlayer(1, "New", { team = { "BakerBram" }, heroes = { BakerBram = {} }, class = class })
		sim:startWave()
		local line, seconds = {}, 0
		while sim.wave <= 3 and not sim:isOver() and seconds < 200 do
			local fighter, front = sim.fighters[1], nil
			for _, monster in sim.monsters do
				if not front or monster.path.length - monster.dist < front.path.length - front.dist then
					front = monster
				end
			end
			if front then
				local dx, dz = fighter.x - front.x, fighter.z - front.z
				local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
				sim:walk(1, front.x + dx / far * 5, front.z + dz / far * 5, -dx, -dz)
				if plays and seconds % 1 < 0.7 then
					sim:attack(1)
				end
			end
			sim:step(0.1)
			seconds += 0.1
			for _, event in sim:drainEvents() do
				if event.t == "cleared" then
					table.insert(
						line,
						string.format("wave %d after %.0f s, %d lives", event.wave, seconds, sim.lives)
					)
				end
			end
		end
		print(class, if plays then "attacks" else "only walks", table.concat(line, "; "), sim.phase)
	end
end
