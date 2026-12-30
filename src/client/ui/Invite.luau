-- The Roblox invite window. Hidden where Roblox does not allow invites (settings, age, platform).
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)

local Invite = {}

function Invite.allowed(): boolean
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, Players.LocalPlayer)
	return ok and can == true
end

function Invite.open()
	if not Invite.allowed() then
		Toast.show("Invites are not available right now.", Kit.colors.red)
		return
	end
	local ok = pcall(SocialService.PromptGameInvite, SocialService, Players.LocalPlayer)
	if not ok then
		Toast.show("Invites are not available right now.", Kit.colors.red)
	end
end

return Invite
