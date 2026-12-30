-- Small button that switches between the overview camera and walking around with the avatar.
local Store = require(script.Parent.Parent.Store)
local CameraRig = require(script.Parent.Parent.world.CameraRig)
local Kit = require(script.Parent.Kit)

local ViewToggle = {}

function ViewToggle.start()
	local root, gui = Kit.screen("ViewToggle", 0)
	local button
	button = Kit.button({
		Name = "View",
		Text = "Walk",
		TextSize = 23,
		Color = Kit.colors.purple,
		Size = UDim2.fromOffset(108, 86),
		Position = UDim2.fromOffset(12, 84),
		Parent = root,
	}, function()
		local overview = CameraRig.toggle()
		button.Text = if overview then "Walk" else "Map view"
		Store.set("walking", not overview)
	end)
	local runId
	Store.observe("run", function(run)
		gui.Enabled = run ~= nil
		if not run then
			runId = nil
		elseif run.runId ~= runId then
			runId = run.runId
			Store.set("walking", false)
			button.Text = "Walk"
		end
	end)
end

return ViewToggle
