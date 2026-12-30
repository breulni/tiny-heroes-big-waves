-- While you are a hero, whatever stands between the camera and you turns glassy instead of blocking the view.
local SeeThrough = {}

local EVERY = 0.1
local CLOSE = 7 -- studs around the line from the camera to the hero
local BEHIND = 6 -- things this far in front of the hero stay solid
local GLASS = 0.8

local nextAt = 0
local glassy = {} -- [model] = true

local function paint(model, transparency)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = transparency
		end
	end
end

local function blocks(model, eye: Vector3, focus: Vector3): boolean
	local line = focus - eye
	local length = line.Magnitude
	local spot = model:GetPivot().Position + Vector3.new(0, 4, 0)
	local along = (spot - eye):Dot(line.Unit)
	if along < -2 or along > length - BEHIND then
		return false
	end
	return (eye + line.Unit * along - spot).Magnitude < CLOSE
end

-- focus = the hero the player is, nil to give everything back its normal look.
function SeeThrough.update(focus: Vector3?)
	local now = os.clock()
	if focus and now < nextAt then
		return
	end
	nextAt = now + EVERY
	local wanted = {}
	local heroes = workspace:FindFirstChild("Heroes")
	if focus and heroes then
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, model in heroes:GetChildren() do
			if model:IsA("Model") and blocks(model, eye, focus) then
				wanted[model] = true
				if not glassy[model] then
					paint(model, GLASS)
				end
			end
		end
	end
	for model in glassy do
		if not wanted[model] then
			paint(model, 0)
		end
	end
	glassy = wanted
end

return SeeThrough
