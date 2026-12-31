-- The avatar of the player as a hero, for pictures: HeroFigure.build(classId, look) -> Model that looks at the camera.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Gear = require(Shared.models.Gear)

local HeroFigure = {}

function HeroFigure.build(classId: string, look: { [string]: string }?): Model?
	local character = Players.LocalPlayer.Character
	if not character then
		return nil
	end
	character.Archivable = true
	local model = character:Clone() :: Model
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Sound") or item:IsA("BillboardGui") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.LocalTransparencyModifier = 0
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	Gear.wear(model, classId, look)
	model:PivotTo(CFrame.identity)
	return model
end

return HeroFigure
