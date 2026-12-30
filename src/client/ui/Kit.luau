-- Shared look and building blocks for every screen: colours, fonts, buttons, panels, scaling.
-- Design at 1100 x 620; Kit.screen scales everything. Touch targets are at least 64 x 56 design pixels.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = {}

Kit.colors = {
	ink = Color3.fromRGB(38, 40, 66), -- text on light, outlines
	paper = Color3.fromRGB(255, 250, 238), -- panel background
	paperDark = Color3.fromRGB(240, 228, 205), -- cards on a panel
	white = Color3.fromRGB(255, 255, 255),
	blue = Color3.fromRGB(64, 156, 255),
	green = Color3.fromRGB(88, 200, 92),
	red = Color3.fromRGB(240, 84, 84),
	orange = Color3.fromRGB(255, 152, 56),
	purple = Color3.fromRGB(160, 100, 245),
	gold = Color3.fromRGB(255, 200, 60),
	gray = Color3.fromRGB(150, 150, 165),
}
Kit.fontBold = Font.fromEnum(Enum.Font.FredokaOne)
Kit.font = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)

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
	return Kit.make("UICorner", { CornerRadius = UDim.new(0, radius or 14) })
end

function Kit.stroke(color: Color3?, thickness: number?): UIStroke
	return Kit.make("UIStroke", {
		Color = color or Kit.colors.ink,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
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
		TextColor3 = Kit.colors.ink,
		TextSize = 20,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 28),
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("TextLabel", p)
end

-- Big friendly title with outline, for text on top of the 3D world.
function Kit.title(props: Props): TextLabel
	local p: Props = { FontFace = Kit.fontBold, TextSize = 34, TextColor3 = Kit.colors.white }
	for k, v in props do
		p[k] = v
	end
	local label = Kit.label(p)
	Kit.make("UIStroke", { Color = Kit.colors.ink, Thickness = 3, Parent = label })
	return label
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
		AutoButtonColor = true,
		TextWrapped = true,
	}
	for k, v in props do
		if k ~= "Color" then
			p[k] = v
		end
	end
	local button = Kit.make("TextButton", p, { Kit.corner(16), Kit.stroke() })
	local pop = Kit.make("UIScale", { Name = "Pop", Parent = button })
	local busy = false
	button.Activated:Connect(function()
		if busy or not onClick then
			return
		end
		busy = true
		pop.Scale = 0.92
		TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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

-- Centered modal panel with a title bar and close button. Returns content frame and the panel.
function Kit.panel(root: Instance, title: string, size: Vector2, onClose: (() -> ())?): (Frame, Frame)
	local panel = Kit.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Kit.colors.paper,
		Active = true,
		Parent = root,
	}, { Kit.corner(22), Kit.stroke(nil, 4) })
	Kit.label({
		Name = "Title",
		Text = title,
		FontFace = Kit.fontBold,
		TextSize = 32,
		Size = UDim2.new(1, -160, 0, 64),
		Position = UDim2.fromOffset(28, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	if onClose then
		Kit.button({
			Name = "Close",
			Text = "X",
			Color = Kit.colors.red,
			Size = UDim2.fromOffset(64, 56),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 6),
			Parent = panel,
		}, onClose)
	end
	local content = Kit.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 68),
		Size = UDim2.new(1, -40, 1, -84),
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
		ScrollBarImageColor3 = Kit.colors.ink,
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
		{ Kit.corner(10) }
	)
	for k, v in props do
		(frame :: any)[k] = v
	end
	local fill = Kit.make(
		"Frame",
		{ BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), Parent = frame },
		{ Kit.corner(10) }
	)
	local label = Kit.label({
		Text = "",
		TextColor3 = Kit.colors.white,
		Size = UDim2.fromScale(1, 1),
		TextSize = 18,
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

function Kit.popIn(gui: GuiObject)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = 0.8
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

return Kit
