-- Short messages at the top of the screen, used for errors and small rewards.
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Kit)

local Toast = {}
local holder

function Toast.show(text: string, color: Color3?)
	if not holder then
		local root = Kit.screen("Toasts", 100)
		holder = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 84),
			Size = UDim2.fromOffset(520, 200),
			Parent = root,
		}, {
			Kit.make(
				"UIListLayout",
				{ Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }
			),
		})
	end
	local label = Kit.label({
		Text = text,
		TextColor3 = Kit.colors.white,
		BackgroundColor3 = color or Kit.colors.ink,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromOffset(500, 44),
		TextSize = 20,
		Parent = holder,
	})
	Kit.corner(14).Parent = label
	local edge = Kit.stroke()
	edge.Parent = label
	TweenService
		:Create(edge, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 2.4), {
			Transparency = 1,
		})
		:Play()
	Kit.popIn(label)
	task.delay(2.4, function()
		TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1, BackgroundTransparency = 1 })
			:Play()
		task.wait(0.3)
		label:Destroy()
	end)
end

return Toast
