-- Short messages at the top of the screen, used for errors and small rewards.
local TweenService = game:GetService("TweenService")
local Banner = require(script.Parent.Banner)
local Kit = require(script.Parent.Kit)

local Toast = {}

local SHOW = 2.2
local MAX = 3
local holder
local labels = {}

local function drop(label)
	local index = table.find(labels, label)
	if index then
		table.remove(labels, index)
		label:Destroy()
	end
end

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
			Kit.make("UIListLayout", {
				Padding = UDim.new(0, 6),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
		})
	end
	-- below a banner, never on top of it
	holder.Position = UDim2.new(0.5, 0, 0, if Banner.showing() then 196 else 84)
	-- The same complaint again only refreshes the old one.
	for _, old in table.clone(labels) do
		if old:GetAttribute("Text") == text then
			drop(old)
		end
	end
	while #labels >= MAX do
		drop(labels[1])
	end
	local accent = color or Kit.colors.edge
	local label = Kit.make("CanvasGroup", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(500, 50),
		Parent = holder,
	})
	Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink:Lerp(accent, 0.28),
		BackgroundTransparency = 0.06,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6),
		Parent = label,
	}, { Kit.corner(5), Kit.rim(2, accent:Lerp(Kit.colors.white, 0.2)) })
	label:SetAttribute("Text", text)
	Kit.label({
		Text = text,
		FontFace = Kit.fontBold,
		TextSize = 21,
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, -2),
		ZIndex = 2,
		Parent = label,
	})
	table.insert(labels, label)
	Kit.popIn(label)
	task.delay(SHOW, function()
		if table.find(labels, label) then
			TweenService:Create(label, TweenInfo.new(0.3), { GroupTransparency = 1 }):Play()
			task.wait(0.3)
			drop(label)
		end
	end)
end

-- Out of sight during a film; what comes in meanwhile is not worth interrupting it.
function Toast.hide(hidden: boolean)
	local gui = holder and holder:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		gui.Enabled = not hidden
	end
end

return Toast
