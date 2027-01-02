-- Which land lies at which arena place. Writing terrain takes a few frames, so the newest wish wins.
local ArenaBuilder = require(script.Parent.ArenaBuilder)

local LandKeeper = {}

local lies, wanted, busy = {}, {}, {}

local function work(index)
	busy[index] = true
	while wanted[index] and wanted[index].mapId ~= lies[index] do
		local wish = wanted[index]
		local ok, err = pcall(function()
			if lies[index] then
				ArenaBuilder.clearLand(lies[index], wish.origin)
			end
			lies[index] = wish.mapId
			ArenaBuilder.buildLand(wish.mapId, wish.origin)
		end)
		if not ok then
			warn("land", wish.mapId, err)
			break
		end
	end
	busy[index] = nil
end

-- The land stays when a run ends: the next run on the same map finds it ready.
function LandKeeper.lay(index: number, mapId: string, origin: Vector3)
	wanted[index] = { mapId = mapId, origin = origin }
	if not busy[index] then
		task.spawn(work, index)
	end
end

return LandKeeper
