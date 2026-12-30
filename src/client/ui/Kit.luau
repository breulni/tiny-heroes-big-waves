-- Shared look and building blocks for every screen: colours, fonts, buttons, panels, scaling.
-- Design at 1100 x 620; Kit.screen scales everything. A phone scales to about 0.5, so buttons used during play
-- are 86 design pixels high to stay at 44 real pixels.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = {}

Kit.colors = {
	ink = Color3.fromRGB(14, 15, 22), -- outlines and backdrops
	paper = Color3.fromRGB(24, 26, 36), -- panel background
	paperDark = Color3.fromRGB(38, 41, 56), -- cards on a panel
	text = Color3.fromRGB(240, 236, 226),
	muted = Color3.fromRGB(168, 166, 176),
	edge = Color3.fromRGB(176, 138, 74), -- old gold frames
	white = Color3.fromRGB(255, 255, 255),
	blue = Color3.fromRGB(38, 116, 178),
	crystal = Color3.fromRGB(80, 200, 255),
	green = Color3.fromRGB(66, 142, 62),
	red = Color3.fromRGB(176, 38, 42),
	orange = Color3.fromRGB(232, 88, 32),
	purple = Color3.fromRGB(112, 62, 196),
	gold = Color3.fromRGB(255, 190, 70),
	gray = Color3.fromRGB(92, 94, 110),
}
Kit.fontTitle = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold) -- short, large titles
Kit.fontBold = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold) -- buttons and numbers
Kit.font = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)

export type Props = { [string]: any }

-- Kit.make("Frame", { Size = ..., Parent = ... }, { child, child })
function Kit.make(class: string, props: Props?, children: { Instance }?): any
	local instance = Instance.new(class) :: any
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	local parent
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

function Kit.corner(radius: number?): UICorner
	return Kit.make("UICorner", { CornerRadius = UDim.new(0, math.min(radius or 6, 10)) })
end

function Kit.stroke(color: Color3?, thickness: number?): UIStroke
	return Kit.make("UIStroke", {
		Color = color or Kit.colors.ink,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Rim of polished metal: light catches the top left and bottom right. The gradient multiplies the colour.
function Kit.rim(thickness: number?, color: Color3?): UIStroke
	local rim = Kit.stroke(color or Kit.colors.edge, thickness or 2)
	Kit.make("UIGradient", {
		Rotation = 55,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(150, 140, 130)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(110, 102, 98)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 235, 225)),
		}),
		Parent = rim,
	})
	return rim
end

function Kit.padding(all: number): UIPadding
	local u = UDim.new(0, all)
	return Kit.make("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

-- Creates a ScreenGui with a full-size, scaled root frame. Put everything in the returned root.
function Kit.screen(name: string, displayOrder: number?): (Frame, ScreenGui)
	local gui = Kit.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = displayOrder or 0,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ClipToDeviceSafeArea = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local root = Kit.make("Frame", { Name = "Root", BackgroundTransparency = 1, Parent = gui })
	local scale = Kit.make("UIScale", { Parent = root })
	local function update()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local s = math.clamp(math.min(size.X / 1100, size.Y / 620), 0.5, 1.6)
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	update()
	return root, gui
end

-- props.Text, props.TextSize, plus any TextLabel property.
function Kit.label(props: Props): TextLabel
	local p: Props = {
		BackgroundTransparency = 1,
		FontFace = Kit.font,
		TextColor3 = Kit.colors.text,
		TextSize = 20,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 28),
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("TextLabel", p)
end

-- Title with outline, for text on top of the 3D world.
function Kit.title(props: Props): TextLabel
	local p: Props = { FontFace = Kit.fontBold, TextSize = 34, TextColor3 = Kit.colors.white }
	for k, v in props do
		p[k] = v
	end
	local label = Kit.label(p)
	Kit.make("UIStroke", { Color = Kit.colors.ink, Thickness = 3, Parent = label })
	return label
end

local LIP = 4 -- design pixels of darker bottom edge

local function shade(value: number): Color3
	return Color3.new(value, value, value)
end

-- A gradient multiplies the button colour, so the lip follows every colour change for free.
local function raised(lip: number): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, shade(1)),
		ColorSequenceKeypoint.new(0.62, shade(0.93)), -- also tints the text, so it stays light until below the letters
		ColorSequenceKeypoint.new(1 - lip - 0.002, shade(0.68)),
		ColorSequenceKeypoint.new(1 - lip, shade(0.38)),
		ColorSequenceKeypoint.new(1, shade(0.38)),
	})
end

local PRESSED = ColorSequence.new(shade(0.8), shade(0.92))

-- Forged plate: dark metal, polished rim and a fine inner line. For everything that shows a value.
function Kit.plate(props: Props): Frame
	local p: Props = { BackgroundColor3 = Kit.colors.paperDark, BackgroundTransparency = 0.04 }
	for k, v in props do
		p[k] = v
	end
	local plate = Kit.make("Frame", p, {
		Kit.corner(6),
		Kit.rim(2),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, shade(1)),
				ColorSequenceKeypoint.new(0.5, shade(0.62)),
				ColorSequenceKeypoint.new(1, shade(0.42)),
			}),
		}),
	})
	Kit.make("Frame", {
		Name = "Inlay",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		ZIndex = 0,
		Parent = plate,
	}, {
		Kit.corner(4),
		Kit.make("UIStroke", { Color = Kit.colors.edge, Thickness = 1, Transparency = 0.72 }),
	})
	return plate
end

-- Depth, highlight, hover and press motion. All motion goes through the "Pop" scale.
local function juice(button: TextButton)
	local height = button.Size.Y.Offset
	local normal = raised(if height > 0 then math.clamp(LIP / height, 0.04, 0.16) else 0.1)
	local gradient = Kit.make("UIGradient", { Rotation = 90, Color = normal, Parent = button })
	local gloss = Kit.make("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Kit.colors.white,
		BackgroundTransparency = 0.72,
		Position = UDim2.fromOffset(4, 3),
		Size = UDim2.new(1, -8, 0, 2),
		ZIndex = 0,
		Parent = button,
	}, { Kit.corner(7) })
	-- Outline around the letters, next to the border stroke that was added first.
	local edge = Kit.make("UIStroke", {
		Name = "TextEdge",
		Color = Kit.colors.ink,
		Thickness = 2,
		Transparency = 0.35,
		Parent = button,
	})
	button:GetPropertyChangedSignal("Interactable"):Connect(function()
		gloss.Visible = button.Interactable
		edge.Transparency = if button.Interactable then 0.35 else 0.8
	end)

	local pop = Kit.make("UIScale", { Name = "Pop", Parent = button })
	local hovering = false
	local function scaleTo(value: number)
		if not GuiService.ReducedMotionEnabled then
			TweenService:Create(pop, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = value }):Play()
		end
	end
	local function release()
		gradient.Color = normal
		scaleTo(if hovering then 1.04 else 1)
	end
	local function pointer(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	button.InputBegan:Connect(function(input)
		if button.Interactable and pointer(input) then
			gradient.Color = PRESSED
			scaleTo(0.94)
		end
	end)
	button.InputEnded:Connect(function(input)
		if pointer(input) then
			release()
		end
	end)
	button.MouseEnter:Connect(function()
		if
			button.Interactable
			and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then
			hovering = true
			scaleTo(1.04)
		end
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		release()
	end)
	return pop
end

-- Kit.button({ Text=, Color=, Size=, Position=, Parent=, TextSize= }, onClick). onClick may yield; double taps are ignored.
function Kit.button(props: Props, onClick: (() -> ())?): TextButton
	local color = props.Color or Kit.colors.blue
	local p: Props = {
		BackgroundColor3 = color,
		FontFace = Kit.fontBold,
		TextSize = 24,
		TextColor3 = Kit.colors.white,
		Size = UDim2.fromOffset(180, 60),
		AutoButtonColor = false,
		TextWrapped = true,
	}
	for k, v in props do
		if k ~= "Color" then
			p[k] = v
		end
	end
	local button = Kit.make("TextButton", p, { Kit.corner(6), Kit.rim(2) })
	local pop = juice(button)
	local busy = false
	button.Activated:Connect(function()
		if busy or not onClick then
			return
		end
		busy = true
		if not GuiService.ReducedMotionEnabled then
			pop.Scale = 0.92
			TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		local ok, err = pcall(onClick)
		busy = false
		if not ok then
			warn(err)
		end
	end)
	return button
end

-- Dims everything behind a panel. A button, because a plain frame lets taps through to buttons below it.
function Kit.backdrop(props: Props): TextButton
	local p: Props = {
		Name = "Backdrop",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.45,
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("TextButton", p)
end

function Kit.setButton(button: TextButton, text: string?, color: Color3?, enabled: boolean?)
	if text then
		button.Text = text
	end
	if color then
		button.BackgroundColor3 = color
	end
	if enabled ~= nil then
		button.Active = enabled
		button.Interactable = enabled
		button.BackgroundTransparency = if enabled then 0 else 0.45
		button.TextTransparency = if enabled then 0 else 0.3
	end
end

-- Centered modal panel with a coloured header and close button. Returns content frame and the panel.
function Kit.panel(
	root: Instance,
	title: string,
	size: Vector2,
	onClose: (() -> ())?,
	accent: Color3?
): (Frame, Frame)
	local panel = Kit.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Kit.colors.paper,
		Active = true,
		Parent = root,
	}, {
		Kit.corner(8),
		Kit.rim(3),
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(shade(1), shade(0.72)) }),
	})
	Kit.make("Frame", {
		Name = "Header",
		BackgroundColor3 = accent or Kit.colors.blue,
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, 60),
		ZIndex = 0,
		Parent = panel,
	}, {
		Kit.corner(5),
		Kit.make("UIGradient", {
			Color = ColorSequence.new(shade(0.85), shade(0.25)),
			Transparency = NumberSequence.new(0.1, 0.55),
		}),
	})
	Kit.title({
		Name = "Title",
		Text = title,
		TextSize = 44,
		FontFace = Kit.fontTitle,
		Size = UDim2.new(1, -160, 0, 60),
		Position = UDim2.fromOffset(28, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	if onClose then
		-- Sticks out over the corner: 86 design pixels without pushing into the content.
		Kit.button({
			Name = "Close",
			Text = "X",
			TextSize = 32,
			Color = Kit.colors.red,
			Size = UDim2.fromOffset(88, 86),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 8, 0, -10),
			ZIndex = 2,
			Parent = panel,
		}, onClose)
	end
	local content = Kit.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 74),
		Size = UDim2.new(1, -40, 1, -80),
		Parent = panel,
	})
	return content, panel
end

function Kit.scroll(props: Props): ScrollingFrame
	local p: Props = {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Kit.colors.edge,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("ScrollingFrame", p)
end

-- Progress bar. Returns the frame and a setter (0..1, text).
function Kit.bar(props: Props, color: Color3): (Frame, (number, string?) -> ())
	local frame = Kit.make(
		"Frame",
		{ BackgroundColor3 = Kit.colors.ink, ClipsDescendants = true },
		{ Kit.corner(4), Kit.rim(2) }
	)
	for k, v in props do
		(frame :: any)[k] = v
	end
	local fill = Kit.make(
		"Frame",
		{ BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), Parent = frame },
		{ Kit.corner(4), Kit.make("UIGradient", { Rotation = 90, Color = raised(0.18) }) }
	)
	local label = Kit.title({
		Text = "",
		Size = UDim2.fromScale(1, 1),
		TextSize = 20,
		ZIndex = 2,
		Parent = frame,
	})
	return frame,
		function(ratio, text)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
			label.Text = text or ""
		end
end

function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Soft round light behind something. Two layers, because the texture itself is faint.
function Kit.glow(parent: Instance, color: Color3, size: UDim2, zindex: number?): Frame
	local holder = Kit.make("Frame", {
		Name = "Glow",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		ZIndex = zindex or 0,
		Parent = parent,
	})
	for i = 1, 3 do
		Kit.make("ImageLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.15 - i * 0.15, 1.15 - i * 0.15),
			Image = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png",
			ImageColor3 = color,
			Parent = holder,
		})
	end
	return holder
end

-- One short overshoot, for a value that just changed.
function Kit.bump(gui: GuiObject, amount: number?)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = amount or 1.18
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Endless gentle breathing. Not for a button itself: its scale belongs to the press motion.
function Kit.pulse(gui: GuiObject, amount: number)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(scale, info, { Scale = amount }):Play()
end

-- Soft light beams that turn a little behind a reward.
function Kit.rays(parent: Instance, color: Color3, size: number): Frame
	local holder = Kit.make("Frame", {
		Name = "Rays",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 0,
		Parent = parent,
	})
	local fade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	for i = 0, 5 do
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, 0, size * 0.09),
			Rotation = i * 30,
			BackgroundColor3 = color,
			Parent = holder,
		}, { Kit.make("UIGradient", { Transparency = fade }) })
	end
	if not GuiService.ReducedMotionEnabled then
		local info = TweenInfo.new(6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(holder, info, { Rotation = 90 }):Play()
	end
	return holder
end

function Kit.popIn(gui: GuiObject)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = 0.8
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

return Kit
