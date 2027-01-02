-- What the parts of the battle screen share: requests, input questions, round buttons and the cooldown ring.
local UserInputService = game:GetService("UserInputService")
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)

local HudKit = {}

HudKit.TOUCH = 84 -- design pixels that stay 44 real ones on a small phone

-- Buttons the tutorial can point at, by name.
HudKit.anchors = {} :: { [string]: GuiObject }

function HudKit.request(action: string, payload: { [string]: any }?): (boolean, any)
	local ok, result = Api.request(action, payload)
	if not ok then
		Toast.show(tostring(result), Kit.colors.red)
	end
	return ok, result
end

function HudKit.keyboard(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

-- Seconds left on this device's clock.
function HudKit.left(moment: number?): number
	return math.max(0, (moment or 0) - os.clock())
end

-- Design pixels the corner buttons take at the bottom: FIGHT on the left, START and its countdown or WAR CRY on
-- the right. With a defender selected the panel stands on the left instead of FIGHT.
function HudKit.corners(): (number, number)
	local run, selection = Store.get("run"), Store.get("selection")
	local panel = selection ~= nil and selection.kind == "tower"
	local left = if panel then 312 else 180
	local right = if run and run.phase == "prep" then 284 else 166
	return left, right
end

-- Width of a Kit.screen root in design pixels.
function HudKit.width(root: GuiObject): number
	local scale = root:FindFirstChildOfClass("UIScale")
	local width = root.AbsoluteSize.X / (if scale then scale.Scale else 1)
	return if width > 1 then width else 1100
end

-- Where the centre of a strip of `width` goes, as offset from the middle of the screen: the middle, unless it
-- would run under a corner button.
function HudKit.dock(root: GuiObject, width: number, left: number, right: number): number
	local screen = HudKit.width(root)
	local low, high = left + width / 2, screen - right - width / 2
	local centre = if low <= high then math.clamp(screen / 2, low, high) else (left + screen - right) / 2
	return centre - screen / 2
end

-- Ring that fills clockwise from the top. Two halves, because a gradient can only hide half a circle at a time.
function HudKit.ring(
	parent: Instance,
	color: Color3,
	zindex: number?
): (Frame, (number) -> (), (Color3) -> ())
	local holder = Kit.make("Frame", {
		Name = "Ring",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = zindex or 1,
		Parent = parent,
	})
	local images, gradients = {}, {}
	for side = 0, 1 do
		local half = Kit.make("Frame", {
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromScale(if side == 0 then 0.5 else 0, 0),
			Size = UDim2.fromScale(0.5, 1),
			Parent = holder,
		})
		images[side] = Kit.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = "rbxasset://textures/ui/Controls/RadialFill@3x.png",
			ImageColor3 = color,
			Position = UDim2.fromScale(if side == 0 then -1 else 0, 0),
			Size = UDim2.fromScale(2, 1),
			Parent = half,
		})
		gradients[side] = Kit.make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.499, 0),
				NumberSequenceKeypoint.new(0.5, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = images[side],
		})
	end
	local shown
	local function set(ratio: number)
		local angle = math.floor(math.clamp(ratio, 0, 1) * 180 + 0.5) * 2
		if angle ~= shown then
			shown = angle
			gradients[0].Rotation = math.min(angle, 180)
			gradients[1].Rotation = math.max(angle, 180)
			images[0].Visible = angle > 0
			images[1].Visible = angle > 180
		end
	end
	set(0)
	return holder, set, function(value)
		images[0].ImageColor3, images[1].ImageColor3 = value, value
	end
end

-- Round forged button: dark bowl, polished rim. props as for Kit.button; Size has to be square.
function HudKit.round(props: Kit.Props, onClick: () -> ()): TextButton
	props.Text = ""
	local button = Kit.button(props, onClick)
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	-- The straight highlight would stick out of a round button.
	local gloss = button:FindFirstChild("Gloss")
	if gloss then
		gloss:Destroy()
	end
	return button
end

-- Key cap in the corner of a button, only shown when playing with a keyboard.
function HudKit.key(parent: Instance, text: string, position: UDim2): Frame
	local cap = Kit.make("Frame", {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(math.max(26, 12 + #text * 11), 24),
		BackgroundColor3 = Kit.colors.ink,
		ZIndex = 8,
		Visible = HudKit.keyboard(),
		Parent = parent,
	}, { Kit.corner(4), Kit.rim(1) })
	Kit.label({
		Text = text,
		FontFace = Kit.fontBold,
		TextSize = 16,
		TextColor3 = Kit.colors.gold,
		TextWrapped = false,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 8,
		Parent = cap,
	})
	local connection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		cap.Visible = HudKit.keyboard()
	end)
	cap.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return cap
end

return HudKit
