-- The camera of the world map: a wide land that scrolls sideways by touch, mouse drag, wheel or gamepad, with layers
-- behind it that move slower. All x values are design pixels on the land.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)

local WorldScroll = {}

local SLOP = 10 -- real pixels a finger may move before a tap is a drag
local MARGIN = 280 -- how far outside the view something is still drawn; also covers the strip beside a notch
local GLIDE = 0.22 -- seconds of mouse speed that a throw keeps going

function WorldScroll.create(root: Frame, width: number, panelWidth: number)
	local gui = root:FindFirstAncestorOfClass("ScreenGui") :: ScreenGui
	local uiScale = root:FindFirstChildOfClass("UIScale") :: UIScale
	local canvas = Kit.make("ScrollingFrame", {
		Name = "Map",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -panelWidth, 1, 0),
		CanvasSize = UDim2.fromOffset(width, 0),
		ScrollingDirection = Enum.ScrollingDirection.X,
		ElasticBehavior = Enum.ElasticBehavior.Always,
		ScrollBarThickness = 0,
		ClipsDescendants = false, -- the land runs on under the panel and beside a notch
		Selectable = false,
		Parent = root,
	})
	local scroll = { canvas = canvas, touched = false }
	local layers: { { frame: Frame, factor: number } } = {}
	local chunks: { { frame: GuiObject, factor: number, from: number, to: number } } = {}
	local listeners: { () -> () } = {}
	local tween: Tween?
	local target = 0

	local function view(): number
		return gui.AbsoluteSize.X / uiScale.Scale - panelWidth
	end

	function scroll.left(): number
		return canvas.CanvasPosition.X / uiScale.Scale
	end

	function scroll.centre(): number
		return scroll.left() + view() / 2
	end

	function scroll.view(): number
		return view()
	end

	local function clamped(x: number): Vector2
		local left = math.clamp(x - view() / 2, 0, math.max(width - view(), 0))
		return Vector2.new(left * uiScale.Scale, 0)
	end

	local function moved()
		local left, half = scroll.left(), view() / 2
		for _, layer in layers do
			local x = half * (1 - layer.factor) - left * layer.factor
			layer.frame.Position = UDim2.fromOffset(x, 0)
		end
		for _, chunk in chunks do
			local shift = half * (1 - chunk.factor) - left * chunk.factor
			chunk.frame.Visible = chunk.to + shift > -MARGIN and chunk.from + shift < 2 * half + MARGIN
		end
		for _, listener in listeners do
			listener()
		end
	end

	local function stop()
		if tween then
			tween:Cancel()
			tween = nil
		end
	end

	-- A layer that moves `factor` times as fast. What stands at land x belongs at x * factor in it, so it is in the
	-- middle of the screen together with the land in front of it.
	function scroll.layer(factor: number, zindex: number): Frame
		local frame = Kit.make("Frame", {
			Name = "Layer",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = zindex,
			Parent = root,
		})
		table.insert(layers, { frame = frame, factor = factor })
		return frame
	end

	-- Only drawn while it is near the screen. from and to are in the pixels of its own layer.
	function scroll.cull(frame: GuiObject, factor: number, from: number, to: number)
		table.insert(chunks, { frame = frame, factor = factor, from = from, to = to })
	end

	function scroll.onMove(listener: () -> ())
		table.insert(listeners, listener)
	end

	scroll.refresh = moved

	-- Brings land x to the middle, at once or in `time` seconds.
	function scroll.go(x: number, time: number?)
		stop()
		target = x
		local goal = clamped(x)
		if not time or GuiService.ReducedMotionEnabled then
			canvas.CanvasPosition = goal
			moved()
			return
		end
		local info = TweenInfo.new(time, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
		tween = TweenService:Create(canvas, info, { CanvasPosition = goal })
		tween:Play()
	end

	-- A button on the land. A drag that starts or ends on it is not a tap.
	function scroll.tap(props: Kit.Props, onTap: () -> ()): TextButton
		local p: Kit.Props =
			{ Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }
		for key, value in props do
			p[key] = value
		end
		local hit = Kit.make("TextButton", p)
		local pressed, from = Vector3.zero, 0
		hit.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				pressed, from = input.Position, canvas.CanvasPosition.X
			end
		end)
		hit.Activated:Connect(function(input)
			local pointer = input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			if
				pointer
				and (
					(input.Position - pressed).Magnitude > SLOP
					or math.abs(canvas.CanvasPosition.X - from) > SLOP
				)
			then
				return
			end
			Sound.play("click")
			onTap()
		end)
		return hit
	end

	-- A ScrollingFrame drags with a finger by itself, but not with a mouse.
	local links: { RBXScriptConnection } = {}
	local dragging: RBXScriptConnection?
	local lastX, lastAt, speed = 0, 0, 0

	local function drag(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local now, step = os.clock(), input.Position.X - lastX
		speed = speed * 0.6 + step / math.max(now - lastAt, 1 / 240) * 0.4
		lastX, lastAt = input.Position.X, now
		local most = canvas.AbsoluteCanvasSize.X - canvas.AbsoluteWindowSize.X
		canvas.CanvasPosition =
			Vector2.new(math.clamp(canvas.CanvasPosition.X - step, 0, math.max(most, 0)), 0)
	end

	local function release()
		if dragging then
			dragging:Disconnect()
			dragging = nil
		end
	end

	local function isOnMap(position: Vector3): boolean
		local from, size = canvas.AbsolutePosition, canvas.AbsoluteSize
		return position.X < from.X + size.X
			and position.Y > from.Y - 200
			and position.Y < from.Y + size.Y + 200
	end

	local function began(input: InputObject)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		if not isOnMap(input.Position) then
			return
		end
		stop()
		scroll.touched = true
		if kind == Enum.UserInputType.MouseButton1 then
			release()
			lastX, lastAt, speed = input.Position.X, os.clock(), 0
			dragging = UserInputService.InputChanged:Connect(drag)
		end
	end

	local function ended(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not dragging then
			return
		end
		release()
		if os.clock() - lastAt < 0.08 and math.abs(speed) > 120 then
			scroll.go(scroll.centre() - speed * GLIDE / uiScale.Scale, 0.6)
		end
	end

	canvas.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			stop()
			scroll.touched = true
		end
	end)

	local function listen()
		for _, link in links do
			link:Disconnect()
		end
		table.clear(links)
		release()
		if gui.Enabled then
			table.insert(links, UserInputService.InputBegan:Connect(began))
			table.insert(links, UserInputService.InputEnded:Connect(ended))
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(listen)
	listen()

	canvas:GetPropertyChangedSignal("CanvasPosition"):Connect(moved)
	-- The first layout of a screen that just opened, and a phone that turns: keep looking at the same place.
	canvas:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
		scroll.go(target)
	end)
	canvas:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
		scroll.go(target)
	end)
	return scroll
end

return WorldScroll
