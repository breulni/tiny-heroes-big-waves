-- While you are a hero, whatever stands between the camera and you turns glassy instead of blocking the view.
local SeeThrough = {}

local EVERY = 0.1
local FOLDERS = { "Heroes", "Monsters" }
local CLOSE = 3 -- studs around the line from the camera to the hero, on top of the size of the model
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
	local size = model:GetExtentsSize()
	local reach = CLOSE + math.max(size.X, size.Z) / 2
	local spot = model:GetPivot().Position + Vector3.new(0, size.Y / 2, 0)
	local along = (spot - eye):Dot(line.Unit)
	if along < -reach or along > length - BEHIND then
		return false
	end
	return (eye + line.Unit * along - spot).Magnitude < reach
end

-- focus = the hero the player is, nil to give everything back its normal look.
function SeeThrough.update(focus: Vector3?)
	local now = os.clock()
	if focus and now < nextAt then
		return
	end
	nextAt = now + EVERY
	local wanted = {}
	if focus then
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, name in FOLDERS do
			local folder = workspace:FindFirstChild(name)
			for _, model in if folder then folder:GetChildren() else {} do
				if model:IsA("Model") and blocks(model, eye, focus) then
					wanted[model] = true
					if not glassy[model] then
						paint(model, GLASS)
					end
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
