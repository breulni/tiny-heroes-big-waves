-- Turns music and effects off and on: a button in the lobby, a row in the corner menu during a run.
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)

local SoundToggle = {}

local views = {} -- every button draws again when any of them is used

local function drawAll()
	for _, draw in views do
		draw()
	end
end

local function toggle()
	Sound.setMuted(not Sound.isMuted())
	drawAll()
end

local function name(): string
	return if Sound.isMuted() then "muted" else "sound"
end

function SoundToggle.row(props: Kit.Props): TextButton
	props.Name = "Sound"
	props.Text = ""
	props.Color = Kit.colors.gray
	local button = Kit.button(props, toggle)
	Icons.onButton(button, "sound", 40):Destroy() -- keeps the room for the icon
	local icon
	table.insert(views, function()
		if icon then
			icon:Destroy()
		end
		icon = Icons.create(name(), 40, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -38, 0.5, -2),
			Parent = button,
		})
		button.Text = if Sound.isMuted() then "Sound off" else "Sound on"
	end)
	drawAll()
	return button
end

function SoundToggle.start()
	-- Below the other screens, so their dimmed backgrounds cover it.
	local root, gui = Kit.screen("SoundToggle", 0)
	local button = Kit.button({
		Name = "Sound",
		Text = "",
		Color = Kit.colors.paperDark,
		Position = UDim2.fromOffset(312, 72),
		Size = UDim2.fromOffset(86, 86),
		Parent = root,
	}, toggle)
	local icon
	table.insert(views, function()
		if icon then
			icon:Destroy()
		end
		icon = Icons.create(name(), 46, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			Parent = button,
		})
	end)
	drawAll()
	Store.observe("run", function(run)
		gui.Enabled = run == nil
	end)
end

return SoundToggle
