-- Speaker button, in the lobby and during a run, that turns music and effects off and on again.
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)

local SoundToggle = {}

function SoundToggle.start()
	-- Below the other screens, so their dimmed backgrounds cover it.
	local root = Kit.screen("SoundToggle", 0)
	local button
	local icon
	local function draw()
		if icon then
			icon:Destroy()
		end
		icon = Icons.create(if Sound.isMuted() then "muted" else "sound", 46, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			Parent = button,
		})
	end
	button = Kit.button({
		Name = "Sound",
		Text = "",
		Color = Kit.colors.gray,
		Size = UDim2.fromOffset(86, 86),
		Parent = root,
	}, function()
		Sound.setMuted(not Sound.isMuted())
		draw()
	end)
	draw()
	Store.observe("run", function(run)
		button.Position = if run then UDim2.fromOffset(12, 178) else UDim2.fromOffset(312, 72)
	end)
end

return SoundToggle
