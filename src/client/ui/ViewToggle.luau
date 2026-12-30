-- Small button that switches between the overview camera and walking around with the avatar.
local Store = require(script.Parent.Parent.Store)
local CameraRig = require(script.Parent.Parent.world.CameraRig)
local Kit = require(script.Parent.Kit)

local ViewToggle = {}

function ViewToggle.start()
	local root, gui = Kit.screen("ViewToggle", 1)
	local button
	button = Kit.button({
		Name = "View",
		Text = "Walk",
		TextSize = 20,
		Color = Kit.colors.purple,
		Size = UDim2.fromOffset(96, 56),
		Position = UDim2.fromOffset(12, 84),
		Parent = root,
	}, function()
		button.Text = if CameraRig.toggle() then "Walk" else "Map view"
	end)
	local runId
	Store.observe("run", function(run)
		gui.Enabled = run ~= nil
		if not run then
			runId = nil
		elseif run.runId ~= runId then
			runId = run.runId
			button.Text = "Walk"
		end
	end)
end

return ViewToggle
