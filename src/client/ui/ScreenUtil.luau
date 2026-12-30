-- Small helpers shared by the lobby screens.
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)

local ScreenUtil = {}

local PANEL_SIZE = Vector2.new(1060, 600)
local pending = false

-- One request at a time, so rebuilt buttons cannot spend twice. Errors are shown as a toast.
function ScreenUtil.request(action: string, payload: { [string]: any }?): (boolean, any)
	if pending then
		return false, nil
	end
	pending = true
	local ok, result = Api.request(action, payload)
	pending = false
	if not ok then
		Toast.show(tostring(result or "That did not work, try again."), Kit.colors.red)
	end
	return ok, result
end

function ScreenUtil.close()
	Store.set("screen", nil)
end

-- A dimmed modal panel that is open while Store "screen" equals name and no run is active.
-- Build the widgets first, then call view.start(render, onOpen).
function ScreenUtil.modal(name: string, title: string)
	local root, gui = Kit.screen(name .. "Screen", 10)
	gui.Enabled = false
	-- A button, so taps do not fall through to the lobby menu underneath.
	Kit.make("TextButton", {
		Name = "Backdrop",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.45,
		Parent = root,
	})
	local content, panel = Kit.panel(root, title, PANEL_SIZE, ScreenUtil.close)
	local view = { gui = gui, root = root, content = content, panel = panel, open = false }

	function view.start(render: () -> (), onOpen: (() -> ())?)
		view.render = function()
			if view.open then
				render()
			end
		end
		local function visibility()
			local open = Store.get("screen") == name and Store.get("run") == nil
			if open == view.open then
				return
			end
			view.open = open
			gui.Enabled = open
			if open then
				if onOpen then
					onOpen()
				end
				Kit.popIn(panel)
				render()
			end
		end
		Store.observe("screen", visibility)
		Store.observe("run", visibility)
		Store.observe("profile", function()
			view.render()
		end)
	end

	return view
end

-- Plain container without background.
function ScreenUtil.box(props: Kit.Props): Frame
	local p: Kit.Props = { BackgroundTransparency = 1 }
	for k, v in props do
		p[k] = v
	end
	return Kit.make("Frame", p)
end

function ScreenUtil.card(props: Kit.Props): Frame
	local p: Kit.Props = { BackgroundColor3 = Kit.colors.paperDark }
	for k, v in props do
		p[k] = v
	end
	return Kit.make("Frame", p, { Kit.corner(14) })
end

-- Red "something to do here" dot in the top right corner of a button.
function ScreenUtil.dot(parent: Instance): Frame
	return Kit.make("Frame", {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -5, 0, 5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Kit.colors.red,
		Visible = false,
		ZIndex = 3,
		Parent = parent,
	}, { Kit.corner(11), Kit.stroke(Kit.colors.white, 3) })
end

local function darken(instance: Instance)
	if instance:IsA("ViewportFrame") or instance:IsA("ImageLabel") then
		instance.ImageColor3 = Color3.new(0, 0, 0)
	elseif instance:IsA("Frame") then
		instance.BackgroundColor3 = Kit.colors.ink
	elseif instance:IsA("TextLabel") then
		instance.TextColor3 = Kit.colors.ink
	end
end

-- Hero art from HeroIcon, with a lettered tile when that fails so a screen never stays empty.
function ScreenUtil.heroIcon(
	props: Kit.Props,
	heroId: string,
	form: number?,
	skinId: string?,
	silhouette: boolean?
): GuiObject
	local ok, icon = pcall(function()
		return require(script.Parent.HeroIcon).create(props, heroId, form, skinId)
	end)
	if not ok or typeof(icon) ~= "Instance" then
		icon = ScreenUtil.card(props)
		Kit.label({
			Text = string.sub(heroId, 1, 1),
			FontFace = Kit.fontBold,
			TextSize = 40,
			Size = UDim2.fromScale(1, 1),
			Parent = icon,
		})
	end
	if silhouette then
		darken(icon)
		for _, child in icon:GetDescendants() do
			darken(child)
		end
		Kit.title({ Text = "?", TextSize = 44, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = icon })
	end
	return icon
end

function ScreenUtil.percent(value: number): string
	local text = string.format("%.1f", value)
	return (string.gsub(text, "%.0$", "")) .. "%"
end

return ScreenUtil
