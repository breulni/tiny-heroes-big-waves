-- Tappable areas floating over things in the arena. Billboards only render when they sit directly in PlayerGui.
local Players = game:GetService("Players")
local Kit = require(script.Parent.Parent.ui.Kit)

local Boards = {}

-- Returns the board, its button and the attachment that carries it.
function Boards.create(
	name: string,
	position: Vector3,
	size: UDim2,
	onClick: () -> ()
): (BillboardGui, TextButton, Attachment)
	local anchor = Instance.new("Attachment")
	anchor.Name = name
	anchor.Parent = workspace.Terrain
	anchor.WorldPosition = position
	local board = Kit.make("BillboardGui", {
		Name = name,
		Adornee = anchor,
		Size = size,
		AlwaysOnTop = true,
		Active = true,
		ResetOnSpawn = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	board.Destroying:Connect(function()
		anchor:Destroy()
	end)
	local button = Kit.make("TextButton", {
		Name = "Button",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AutoButtonColor = false,
		Parent = board,
	})
	button.Activated:Connect(onClick)
	return board, button, anchor
end

return Boards
