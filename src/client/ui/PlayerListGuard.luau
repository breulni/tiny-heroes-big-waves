-- Roblox draws its player list over the top right corner, where runs have the Leave button and panels their
-- close button. It would also take the clicks, so it only shows while just standing in the lobby.
local StarterGui = game:GetService("StarterGui")
local Store = require(script.Parent.Parent.Store)

local PlayerListGuard = {}

local function update()
	local free = Store.get("run") == nil and Store.get("screen") == nil and Store.get("result") == nil
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, free)
end

function PlayerListGuard.start()
	Store.observe("run", update)
	Store.observe("screen", update)
	Store.observe("result", update)
end

return PlayerListGuard
