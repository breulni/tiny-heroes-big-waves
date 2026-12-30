-- Single entry point for everything a client can ask. Checks shape and rate, then calls the handler.
local Players = game:GetService("Players")
local Net = require(script.Parent.Net)

local Router = {}

local RATE = 12 -- requests per second, with a small burst
local BURST = 24
-- Party actions build arenas and look up friends, so they get a much smaller budget.
local HEAVY_RATE = 0.5
local HEAVY_BURST = 6
local buckets, heavyBuckets = {}, {}
local handlers, heavy = {}, {}

function Router.on(action: string, handler: (Player, any) -> (boolean, any), isHeavy: boolean?)
	handlers[action] = handler
	heavy[action] = isHeavy
end

local function allowed(list, player, rate, burst)
	local now = os.clock()
	local bucket = list[player]
	if not bucket then
		bucket = { tokens = burst, at = now }
		list[player] = bucket
	end
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.at) * rate)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function Router.handle(player: Player, action: any, payload: any)
	if not allowed(buckets, player, RATE, BURST) then
		return false, "Slow down a little."
	end
	local handler = type(action) == "string" and handlers[action]
	if not handler then
		return false, "Unknown action."
	end
	if payload ~= nil and type(payload) ~= "table" then
		return false, "Bad request."
	end
	if heavy[action] and not allowed(heavyBuckets, player, HEAVY_RATE, HEAVY_BURST) then
		return false, "One moment, try again in a few seconds."
	end
	local ok, success, result = pcall(handler, player, payload or {})
	if not ok then
		warn(string.format("[Router] %s failed: %s", action, tostring(success)))
		return false, "Something went wrong."
	end
	return success == true, result
end

function Router.start()
	Net.request.OnServerInvoke = Router.handle
	Players.PlayerRemoving:Connect(function(player)
		buckets[player], heavyBuckets[player] = nil, nil
	end)
end

return Router
