-- Writes the parts of a hero for a pose: joints first, then every part in one bulk move for all heroes together.
-- Squash and stretch changes sizes too, so it is only for short moments.
local Squash = {}

local UP = Vector3.yAxis

-- joints = { [name] = { rest = CFrame relative to the feet } }; call while the model is in its resting pose.
function Squash.capture(model: Model, joints)
	local root = model:GetPivot()
	local list = {}
	local function add(part: BasePart, joint)
		local offset = root:ToObjectSpace(part.CFrame)
		local size = part.Size
		-- the local axis that points up takes the height factor
		local x, y, z =
			math.abs(offset.RightVector:Dot(UP)),
			math.abs(offset.UpVector:Dot(UP)),
			math.abs(offset.LookVector:Dot(UP))
		local up = if x > y and x > z then Vector3.xAxis elseif y >= z then UP else Vector3.zAxis
		local own = if joint then joint.rest:ToObjectSpace(offset) else offset
		table.insert(list, {
			part = part,
			joint = joint,
			offset = own,
			position = own.Position,
			rotation = own.Rotation,
			high = size * up,
			broad = size * (Vector3.one - up),
		})
	end
	for _, item in model:GetChildren() do
		local joint = joints[item.Name]
		if joint then
			for _, part in item:GetDescendants() do
				if part:IsA("BasePart") then
					add(part, joint)
				end
			end
		elseif item:IsA("BasePart") and not item:GetAttribute("Ring") then
			add(item, nil)
		end
	end
	return list
end

-- Queues every part. Each joint already has its `turn`; the bulk move happens at the end of the frame.
function Squash.write(list, joints, root: CFrame, parts: { BasePart }, frames: { CFrame })
	for _, joint in joints do
		joint.world = root * joint.rest * joint.turn
	end
	local n = #parts
	for i, item in list do
		parts[n + i] = item.part
		frames[n + i] = (if item.joint then item.joint.world else root) * item.offset
	end
end

function Squash.stretch(list, joints, root: CFrame, wide: number, tall: number, parts, frames)
	local factor = Vector3.new(wide, tall, wide)
	for _, joint in joints do
		joint.world = root * (joint.rest.Rotation + joint.rest.Position * factor) * joint.turn
	end
	local n = #parts
	for i, item in list do
		item.part.Size = item.broad * wide + item.high * tall
		parts[n + i] = item.part
		frames[n + i] = (if item.joint then item.joint.world else root)
			* (item.rotation + item.position * factor)
	end
end

function Squash.restore(list)
	for _, item in list do
		item.part.Size = item.broad + item.high
	end
end

return Squash
