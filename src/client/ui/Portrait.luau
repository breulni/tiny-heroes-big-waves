-- A 3D model as a picture: a ViewportFrame with the camera fitted around it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(script.Parent.Kit)

local Portrait = {}

local FOV = 30
local builders = {}

-- Models come from Shared.models; a missing or broken one gives nil instead of an empty screen.
local function build(source: string, ...): Model?
	if builders[source] == nil then
		local ok, result = pcall(function(name)
			return require(Shared.models[name])
		end, source)
		if not ok then
			warn(result)
		end
		builders[source] = ok and result
	end
	if not builders[source] then
		return nil
	end
	local ok, model = pcall(builders[source].build, ...)
	if not ok then
		warn(model)
		return nil
	end
	return model
end

function Portrait.hero(heroId: string, form: number, skinId: string?): Model?
	return build("HeroModels", heroId, form, skinId)
end

function Portrait.monster(monsterId: string): Model?
	return build("MonsterModels", monsterId)
end

-- close 1 shows the whole model, smaller zooms in on the upper part.
function Portrait.show(parent: GuiObject, model: Model, close: number?, yaw: number?): ViewportFrame
	local zoom = close or 1
	local viewport = Kit.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Ambient = Color3.fromRGB(128, 126, 146),
		LightColor = Color3.fromRGB(255, 226, 184),
		LightDirection = Vector3.new(0.5, -0.8, 0.7),
		Parent = parent,
	})
	local box, size = model:GetBoundingBox()
	-- The model faces -Z, so the camera stands on that side, turned a little and raised.
	local direction = CFrame.fromEulerAnglesYXZ(-math.rad(12), math.pi + math.rad(yaw or 26), 0).LookVector
		* -1
	local distance = size.Magnitude / 2 * 0.92 * zoom / math.sin(math.rad(FOV / 2))
	local target = box.Position + Vector3.new(0, size.Y * 0.5 * (1 - zoom) * 0.75, 0)
	viewport.CurrentCamera = Kit.make("Camera", {
		FieldOfView = FOV,
		CFrame = CFrame.lookAt(target + direction * distance, target),
		Parent = viewport,
	})
	model.Parent = viewport
	return viewport
end

return Portrait
