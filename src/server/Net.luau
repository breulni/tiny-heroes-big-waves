-- Creates the three remotes and offers one way to push data to a client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local request = Instance.new("RemoteFunction")
request.Name = "Request"
request.Parent = folder
local push = Instance.new("RemoteEvent")
push.Name = "Push"
push.Parent = folder
local snapshot = Instance.new("UnreliableRemoteEvent")
snapshot.Name = "Snapshot"
snapshot.Parent = folder
folder.Parent = ReplicatedStorage

return {
	request = request,
	snapshot = snapshot,
	push = function(player: Player, channel: string, data: any)
		if player.Parent then
			push:FireClient(player, channel, data)
		end
	end,
}
