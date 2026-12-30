-- The textured meshes in ReplicatedStorage.Models (assets/Models.rbxm, made by tools/models).
-- Every model stands on y = 0, faces -Z, and has a "Body" plus sub models (ArmR, LegL, WingR, ...) that turn
-- around their WorldPivot.
local Models = {}

local library = game:GetService("ReplicatedStorage"):WaitForChild("Models")

local function find(key: string)
	local at: Instance? = library
	for _, step in string.split(key, "/") do
		at = at and at:FindFirstChild(step)
	end
	return at
end

function Models.has(key: string): boolean
	return find(key) ~= nil
end

function Models.clone(key: string): Model
	local template = find(key)
	assert(template, "no model " .. key)
	local model = template:Clone() :: Model
	model.WorldPivot = CFrame.identity
	for _, joint in model:GetChildren() do
		local pivot = joint:GetAttribute("Pivot")
		if pivot then
			(joint :: Model).WorldPivot = CFrame.new(pivot)
		end
	end
	return model
end

function Models.height(model: Model): number
	local body = model:FindFirstChild("Body") :: BasePart
	return body.Position.Y + body.Size.Y / 2
end

-- Scenery: puts a prop in the world, `scale` times its natural size. Returns the model.
function Models.place(parent: Instance, key: string, cframe: CFrame, scale: number?, shadow: boolean?): Model
	local model = Models.clone("prop/" .. key)
	if scale and scale ~= 1 then
		model:ScaleTo(scale)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = shadow ~= false
		end
	end
	model:PivotTo(cframe)
	model.Parent = parent
	return model
end

return Models
