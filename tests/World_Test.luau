local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local MapLighting = require(Shared.config.MapLighting)
local Layout = require(game:GetService("ServerScriptService").Server.world.Layout)

return function(t)
	local expect = t.expect
	t.test("every map and the lobby have lighting", function()
		for _, id in Maps.ORDER do
			expect.truthy(MapLighting[id])
		end
		expect.truthy(MapLighting.Lobby)
	end)
	t.test("decoration is refused on the path and near slots", function()
		for _, map in Maps.defs do
			local layout = Layout.new(map)
			for _, slot in map.slots do
				expect.falsy(layout:isFree(slot[1] + 4, slot[2], 1))
			end
			for _, path in map.paths do
				for i = 1, #path - 1 do
					expect.falsy(
						layout:isFree(
							(path[i][1] + path[i + 1][1]) / 2,
							(path[i][2] + path[i + 1][2]) / 2,
							0.5
						)
					)
				end
			end
		end
	end)
	t.test("tall decoration may not hide what is behind it", function()
		local layout = Layout.new({ paths = { { { -20, 0 }, { 20, 0 } } }, slots = {} })
		expect.truthy(layout:isFree(0, 12, 1, 0))
		expect.falsy(layout:isFree(0, 12, 1, 20))
		expect.truthy(layout:isFree(0, -12, 1, 20))
	end)
	t.test("reserved spots are kept", function()
		local layout = Layout.new({ paths = {}, slots = {} })
		layout:reserve(0, 0, 3)
		expect.falsy(layout:isFree(2, 0, 1))
		expect.truthy(layout:isFree(10, 0, 1))
	end)
end
