-- Real squash and stretch for a part built model. Used for short pops only: it writes every part,
-- so idle and walking motion stays on the much cheaper PivotTo.
local Squash = {}

local UP = Vector3.yAxis

-- Call while the model is in a neutral pose.
function Squash.capture(model: Model)
	local root = model:GetPivot()
	local list = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local offset = root:ToObjectSpace(part.CFrame)
			local x, y, z =
				math.abs(offset.RightVector:Dot(UP)),
				math.abs(offset.UpVector:Dot(UP)),
				math.abs(offset.LookVector:Dot(UP))
			table.insert(list, {
				part = part,
				offset = offset,
				position = offset.Position,
				rotation = offset.Rotation,
				size = part.Size,
				-- the local axis that points up takes the height factor
				axis = if x > y and x > z then 1 elseif y >= z then 2 else 3,
			})
		end
	end
	return list
end

function Squash.apply(list, root: CFrame, wide: number, tall: number)
	local stretch = Vector3.new(wide, tall, wide)
	for _, item in list do
		local axis, size = item.axis, item.size
		item.part.Size = Vector3.new(
			size.X * (if axis == 1 then tall else wide),
			size.Y * (if axis == 2 then tall else wide),
			size.Z * (if axis == 3 then tall else wide)
		)
		item.part.CFrame = root * (item.rotation + item.position * stretch)
	end
end

function Squash.restore(list, root: CFrame)
	for _, item in list do
		item.part.Size = item.size
		item.part.CFrame = root * item.offset
	end
end

return Squash
