-- Row in the corner menu that switches between the overview camera and walking around with your avatar.
local Store = require(script.Parent.Parent.Store)
local CameraRig = require(script.Parent.Parent.world.CameraRig)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)

local ViewToggle = {}

function ViewToggle.row(props: Kit.Props, onUsed: () -> ()): TextButton
	props.Name = "View"
	props.Text = "Walk"
	props.Color = Kit.colors.purple
	local button = Kit.button(props, function()
		Store.set("walking", not CameraRig.toggle())
		onUsed()
	end)
	Icons.onButton(button, "walk", 40)
	Store.observe("walking", function(walking)
		button.Text = if walking then "Map view" else "Walk"
	end)
	-- Every run starts with the overview, see CameraRig.enter.
	local runId
	Store.observe("run", function(run)
		if run and run.runId ~= runId then
			Store.set("walking", false)
		end
		runId = run and run.runId
	end)
	return button
end

return ViewToggle
