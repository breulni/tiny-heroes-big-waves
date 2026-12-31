-- Switches walking with the avatar (keys, thumbstick) on and off. Roblox has two sets of player scripts: the new one
-- lives in StarterPlayer, the old one in PlayerScripts. Which one a place gets is a setting of that place
-- (Workspace.PlayerScriptsUseInputActionSystem), so both have to work.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

local Controls = {}

local wanted = true
local apply: ((boolean) -> ())?

local function find(): ((boolean) -> ())?
	local new = StarterPlayer:FindFirstChild("PlayerModule")
	if new then
		local control = (require(new) :: any).ControlModule
		return function(on)
			control.Enabled = on
		end
	end
	local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local old = scripts and scripts:FindFirstChild("PlayerModule")
	if old then
		local controls = (require(old) :: any):GetControls()
		return function(on)
			controls:Enable(on)
		end
	end
	return nil
end

function Controls.set(on: boolean)
	wanted = on
	GuiService.TouchControlsEnabled = on -- hides the thumbstick and the jump button
	if apply then
		apply(on)
	end
end

-- The player scripts can arrive later than ours. Never wait for them inside the game code: that once stopped
-- everybody from walking.
task.spawn(function()
	while not apply do
		apply = find()
		task.wait(0.1)
	end
	(apply :: any)(wanted)
end)

return Controls
