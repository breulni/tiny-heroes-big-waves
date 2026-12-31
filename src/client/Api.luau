-- The only way the client talks to the server. It sends intentions, never amounts or outcomes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestRemote = remotes:WaitForChild("Request")

local Api = {}
Api.push = remotes:WaitForChild("Push")
Api.snapshot = remotes:WaitForChild("Snapshot")

-- Returns ok (bool), result (any) or a short English error message meant for the player.
function Api.request(action: string, payload: { [string]: any }?): (boolean, any)
	local success, ok, result = pcall(requestRemote.InvokeServer, requestRemote, action, payload or {})
	if not success then
		return false, "No connection, try again."
	end
	return ok, result
end

return Api
