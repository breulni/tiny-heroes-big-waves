-- The dark cloth under the armor: covers the whole avatar, so no bare arms and no street clothes show between the plates.
-- Everything it takes off waits in a folder on the character and comes back with Underlayer.off.
local Underlayer = {}

local NAME = "StreetClothes"
local LIMBS = {
	"LeftArmColor3",
	"RightArmColor3",
	"LeftLegColor3",
	"RightLegColor3",
	"TorsoColor3",
}
-- accessories on these points stick out through a plate
local UNDER = {
	BodyFrontAttachment = true,
	BodyBackAttachment = true,
	LeftCollarAttachment = true,
	RightCollarAttachment = true,
	NeckAttachment = true,
	LeftShoulderAttachment = true,
	RightShoulderAttachment = true,
	WaistFrontAttachment = true,
	WaistBackAttachment = true,
	WaistCenterAttachment = true,
}

local function worn(item: Instance): boolean
	local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
	if not handle then
		return false
	end
	if handle:FindFirstChildOfClass("WrapLayer") then
		return true
	end
	local attachment = handle:FindFirstChildOfClass("Attachment")
	return attachment ~= nil and UNDER[attachment.Name] == true
end

function Underlayer.off(character: Model)
	local street = character:FindFirstChild(NAME)
	if not street then
		return
	end
	local colors = character:FindFirstChildOfClass("BodyColors")
	for _, limb in LIMBS do
		local color = street:GetAttribute(limb)
		if colors and color then
			(colors :: any)[limb] = color
		end
	end
	for _, item in street:GetChildren() do
		item.Parent = character
	end
	street:Destroy()
end

function Underlayer.on(character: Model, color: Color3)
	Underlayer.off(character)
	local colors = character:FindFirstChildOfClass("BodyColors")
	if not colors then
		return -- a mannequin
	end
	local street = Instance.new("Folder")
	street.Name = NAME
	for _, limb in LIMBS do
		street:SetAttribute(limb, (colors :: any)[limb]);
		(colors :: any)[limb] = color
	end
	for _, item in character:GetChildren() do
		if item:IsA("Clothing") or item:IsA("ShirtGraphic") or worn(item) then
			item.Parent = street
		end
	end
	street.Parent = character
end

return Underlayer
