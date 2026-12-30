-- Single entry point for everything a client can ask. Checks shape and rate, then calls the handler.
local Players = game:GetService("Players")
local Net = require(script.Parent.Net)

local Router = {}

local RATE = 12 -- requests per second, with a small burst
local BURST = 24
local buckets = {}
local handlers = {}

function Router.on(action: string, handler: (Player, any) -> (boolean, any))
	handlers[action] = handler
end

local function allowed(player)
	local now = os.clock()
	local bucket = buckets[player]
	if not bucket then
		bucket = { tokens = BURST, at = now }
		buckets[player] = bucket
	end
	bucket.tokens = math.min(BURST, bucket.tokens + (now - bucket.at) * RATE)
	bucket.at = now
	if bucket.tokens < 1 then return false end
	bucket.tokens -= 1
	return true
end

function Router.handle(player: Player, action: any, payload: any)
	if not allowed(player) then return false, "Slow down a little." end
	local handler = type(action) == "string" and handlers[action]
	if not handler then return false, "Unknown action." end
	if payload ~= nil and type(payload) ~= "table" then return false, "Bad request." end
	local ok, success, result = pcall(handler, player, payload or {})
	if not ok then
		warn(string.format("[Router] %s failed: %s", action, tostring(success)))
		return false, "Something went wrong."
	end
	return success == true, result
end

function Router.start()
	Net.request.OnServerInvoke = Router.handle
	Players.PlayerRemoving:Connect(function(player) buckets[player] = nil end)
end

return Router
