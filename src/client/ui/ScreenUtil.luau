-- Shared parts of the full screen menus: opening and closing, header, purse, cards, requests.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Sound = require(script.Parent.Parent.world.Sound)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Scene = require(script.Parent.Scene)
local Toast = require(script.Parent.Toast)

local ScreenUtil = {}

ScreenUtil.EDGE = 24 -- free space left and right of the content
local HEADER = 96
local pending = false

-- One request at a time, so rebuilt buttons cannot spend twice. Errors are shown as a toast, `success` too.
function ScreenUtil.request(action: string, payload: { [string]: any }?, success: string?): (boolean, any)
	if pending then
		return false, nil
	end
	pending = true
	local ok, result = Api.request(action, payload)
	pending = false
	if not ok then
		Sound.play("error")
		Toast.show(tostring(result or "That did not work, try again."), Kit.colors.red)
	elseif success then
		Sound.play("reward")
		Toast.show(success, Kit.colors.green)
	end
	return ok, result
end

function ScreenUtil.close()
	Store.set("screen", nil)
end

function ScreenUtil.go(screen: string)
	Store.set("screen", screen)
end

-- Stars (and tickets) of the player, always up to date. Right aligned at `position`.
function ScreenUtil.purse(parent: Instance, position: UDim2, tickets: boolean?): Frame
	local holder = Kit.make("Frame", {
		Name = "Purse",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = position,
		Size = UDim2.fromOffset(300, 48),
		ZIndex = 3,
		Parent = parent,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 22),
		}),
	})
	local function amount(order: number, icon: string, field: string)
		local row, label = Icons.row({
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			Parent = holder,
		}, icon, 36, { Text = "", FontFace = Kit.fontBold, TextSize = 32 })
		Store.observe("profile", function(profile)
			label.Text = tostring(profile and profile[field] or 0)
			row.Visible = profile ~= nil
		end)
	end
	if tickets then
		amount(1, "ticket", "luckyTickets")
	end
	amount(2, "star", "stars")
	return holder
end

-- Uses the strip beside the Roblox buttons as well: on a phone that strip is a sixth of the screen.
-- `fit(left, right)` gets the space those buttons take, in design pixels, now and after every change.
function ScreenUtil.tall(gui: ScreenGui, root: Frame, fit: ((number, number) -> ())?)
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	if not fit then
		return
	end
	local function update()
		local free = GuiService.TopbarInset
		local scale = (root :: any).UIScale.Scale
		if free.Width > 0 and gui.AbsoluteSize.X > 0 then
			local left = (free.Min.X - gui.AbsolutePosition.X) / scale
			local right = (gui.AbsolutePosition.X + gui.AbsoluteSize.X - free.Max.X) / scale
			fit(math.max(left, 0), math.max(right, 0))
		end
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
end

-- The one button on a screen that matters: fire inside, letters in front of it.
function ScreenUtil.fireButton(props: Kit.Props, onClick: () -> ()): TextButton
	local text, size = props.Text, props.TextSize or 40
	props.Text = ""
	props.Color = Kit.colors.orange
	local button = Kit.button(props, onClick)
	local inner = Kit.make("Frame", {
		Name = "Fire",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(3, 5),
		Size = UDim2.new(1, -6, 1, -11),
		Parent = button,
	})
	local glow = Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(1.5, 2.6),
		ImageColor3 = Kit.colors.gold,
		ImageTransparency = 0.25,
		Parent = inner,
	})
	Scene.loop(glow, 0.9, { ImageTransparency = 0.5, Size = UDim2.fromScale(1.7, 2.2) }, true)
	Scene.embers(inner, 6, Color3.fromRGB(255, 226, 150))
	Kit.title({
		Name = "Label",
		Text = text,
		TextSize = size,
		TextWrapped = false,
		Position = UDim2.fromOffset(0, -2),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Parent = button,
	})
	return button
end

-- A full screen menu that is open while Store "screen" equals name and no run is active.
-- Without a title the caller draws its own header. Build the widgets first, then call view.start(render, onOpen).
function ScreenUtil.stage(name: string, title: string?, accent: Color3, tickets: boolean?)
	local root, gui = Kit.screen(name .. "Screen", 10)
	gui.Enabled = false
	local view = { gui = gui, root = root, open = false } :: any
	local bleed = Scene.bleed(root)
	view.bleed = bleed

	if title then
		Scene.gradient({ Name = "Sky", Parent = bleed }, {
			Kit.colors.ink:Lerp(accent, 0.3),
			Kit.colors.ink:Lerp(accent, 0.08),
			Kit.colors.ink,
		})
		Scene.image("glow", {
			Position = UDim2.fromScale(0.5, 0.1),
			Size = UDim2.new(1.3, 0, 0, 900),
			ImageColor3 = accent,
			ImageTransparency = 0.78,
			Parent = bleed,
		})
		Scene.embers(bleed, 9, accent:Lerp(Kit.colors.gold, 0.4))
		Scene.vignette(bleed, 0.6)
		view.title = Kit.title({
			Name = "Title",
			Text = title,
			FontFace = Kit.fontTitle,
			TextSize = 70,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = false,
			Position = UDim2.fromOffset(ScreenUtil.EDGE, 6),
			Size = UDim2.new(1, -480, 0, 74),
			Parent = root,
		})
		Scene.rule({
			Position = UDim2.fromOffset(ScreenUtil.EDGE, 82),
			Size = UDim2.new(1, -2 * ScreenUtil.EDGE, 0, 2),
			Parent = root,
		})
		view.purse = ScreenUtil.purse(root, UDim2.new(1, -ScreenUtil.EDGE - 116, 0, 18), tickets)
	end
	-- view.back = the screen this one was opened from, if it was not the lobby
	view.close = ScreenUtil.closeButton(root, function()
		if view.back then
			ScreenUtil.go(view.back)
		else
			ScreenUtil.close()
		end
	end)
	ScreenUtil.tall(gui, root, function(left, right)
		view.close.Position = UDim2.new(1, -12 - right, 0, 6)
		if view.title then
			view.title.Position = UDim2.fromOffset(math.max(ScreenUtil.EDGE, left + 14), 6)
			view.purse.Position = UDim2.new(1, -ScreenUtil.EDGE - 116 - right, 0, 18)
		end
	end)

	view.content = ScreenUtil.box({
		Name = "Content",
		Position = UDim2.fromOffset(ScreenUtil.EDGE, HEADER),
		Size = UDim2.new(1, -2 * ScreenUtil.EDGE, 1, -HEADER - 12),
		Parent = root,
	})

	function view.start(render: () -> (), onOpen: (() -> ())?, onClose: (() -> ())?)
		view.render = function()
			if view.open then
				render()
			end
		end
		local home = view.content.Position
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
				render()
				if not GuiService.ReducedMotionEnabled then
					view.content.Position = home + UDim2.fromOffset(0, 36)
					TweenService
						:Create(
							view.content,
							TweenInfo.new(0.28, Enum.EasingStyle.Quint),
							{ Position = home }
						)
						:Play()
				end
			elseif onClose then
				onClose()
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

function ScreenUtil.closeButton(parent: Instance, onClick: () -> ()): TextButton
	return Kit.button({
		Name = "Close",
		Text = "X",
		TextSize = 34,
		Color = Kit.colors.paperDark,
		Size = UDim2.fromOffset(92, 86),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		ZIndex = 4,
		Parent = parent,
	}, onClick)
end

-- Plain container without background.
function ScreenUtil.box(props: Kit.Props): Frame
	local p: Kit.Props = { BackgroundTransparency = 1 }
	for k, v in props do
		p[k] = v
	end
	return Kit.make("Frame", p)
end

-- Dark plate with a thin edge. A lit card gets its accent as light from below and as edge.
function ScreenUtil.card(props: Kit.Props, accent: Color3?, strong: boolean?): Frame
	local p: Kit.Props = { BackgroundColor3 = Kit.colors.white }
	for k, v in props do
		p[k] = v
	end
	local top = Kit.colors.paper
	local bottom = if accent then top:Lerp(accent, if strong then 0.5 else 0.26) else Kit.colors.ink
	return Kit.make("Frame", p, {
		Kit.corner(6),
		Kit.stroke(
			if accent then accent:Lerp(Kit.colors.ink, if strong then 0 else 0.35) else Kit.colors.gray,
			if strong then 3 else 1.5
		),
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }),
	})
end

-- Turns a card into something you can tap, without the button look.
function ScreenUtil.tap(card: Frame, onClick: () -> ()): TextButton
	local hit = Kit.make("TextButton", {
		Name = "Hit",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 8,
		Parent = card,
	})
	hit.Activated:Connect(function()
		Sound.play("click")
		onClick()
	end)
	return hit
end

-- One line of text. Shrinks before it would break, down to a size that is still readable on a phone.
function ScreenUtil.line(props: Kit.Props): TextLabel
	local p: Kit.Props = { TextScaled = true, FontFace = Kit.fontBold }
	for k, v in props do
		p[k] = v
	end
	local size = p.TextSize or 24
	p.TextSize = nil
	local label = Kit.label(p)
	label.TextScaled = true -- again: turning wrapping on or off can switch it off, and properties have no order
	Kit.make("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 15, Parent = label })
	return label
end

-- Red "something to do here" dot in the top right corner of a button.
function ScreenUtil.dot(parent: Instance): Frame
	local dot = Kit.make("Frame", {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(24, 24),
		Rotation = 45,
		BackgroundColor3 = Kit.colors.red,
		Visible = false,
		ZIndex = 3,
		Parent = parent,
	}, { Kit.corner(4), Kit.stroke(Kit.colors.gold, 2) })
	Kit.pulse(dot, 1.22)
	return dot
end

function ScreenUtil.percent(value: number): string
	local text = string.format("%.1f", value)
	return (string.gsub(text, "%.0$", "")) .. "%"
end

return ScreenUtil
