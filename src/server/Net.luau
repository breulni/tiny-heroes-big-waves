-- Creates the remotes and offers one way to push data to a client.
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
local steer = Instance.new("UnreliableRemoteEvent")
steer.Name = "Steer"
steer.Parent = folder
folder.Parent = ReplicatedStorage

return {
	request = request,
	snapshot = snapshot,
	steer = steer,
	push = function(player: Player, channel: string, data: any)
		if player.Parent then
			push:FireClient(player, channel, data)
		end
	end,
}
