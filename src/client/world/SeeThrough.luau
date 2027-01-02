-- While you are a hero, whatever stands between the camera and you turns glassy instead of blocking the view.
local Detail = require(script.Parent.Detail)

local SeeThrough = {}

local EVERY = 0.1
local FOLDERS = { "Heroes", "Monsters" }
local BESIDE = 1.6 -- studs a defender may stand beside that line, on top of its own width
-- monsters crowd around you: the ones right before your hero turn to light glass, so you never lose yourself
local CROWD = { close = 0.8, behind = 1, glass = 0.7 }
local BOSS_GLASS = 0.45 -- you have to see what a boss winds up; the outline of the hero shines through it
local BOSS_HEIGHT = 11
-- Scenery right in front of the camera, like the posts of a gate, goes away completely.
local SCENERY = 9 -- studs around the camera
local HUGE = 60 -- ground and backdrop stay

local nextAt = 0
local glassy = {} -- [model or part] = true
local arena: Model? = nil
local parts: { BasePart } = {}

local function paint(model, transparency)
	if model:IsA("BasePart") then
		model.LocalTransparencyModifier = if transparency > 0 then 1 else 0
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = transparency
		end
	end
end

local function blocks(model, eye: Vector3, focus: Vector3, close: number, behind: number): boolean
	local line = focus - eye
	local length = line.Magnitude
	local size = model:GetExtentsSize()
	local reach = close + math.max(size.X, size.Z) / 2
	local spot = model:GetPivot().Position + Vector3.new(0, size.Y / 2, 0)
	local along = (spot - eye):Dot(line.Unit)
	if along < -reach or along > length - behind then
		return false
	end
	return (eye + line.Unit * along - spot).Magnitude < reach
end

-- A defender between the camera and you steps out of the picture and leaves the stone it stands on.
-- Half a ghost looked broken, and its dark base alone looked like a hole.
local function inFront(model, eye: Vector3, focus: Vector3): boolean
	local flat = (focus - eye) * Vector3.new(1, 0, 1)
	local to = (model:GetPivot().Position - eye) * Vector3.new(1, 0, 1)
	local along = to:Dot(flat.Unit)
	if along > flat.Magnitude - 2 or along < -4 then
		return false
	end
	local size = model:GetExtentsSize()
	return (to - flat.Unit * along).Magnitude < BESIDE + math.min(size.X, size.Z) / 2
end

-- The upright things in the arena of this run, collected once per arena.
local function standing(focus: Vector3): { BasePart }
	if arena and arena.Parent then
		return parts
	end
	local nearest
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, 1, 6) == "Arena_" then
			local distance = (child:GetPivot().Position - focus).Magnitude
			if not nearest or distance < nearest then
				arena, nearest = child, distance
			end
		end
	end
	parts = {}
	for _, part in arena and arena:GetDescendants() or {} do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local size = part.ExtentsSize
			if math.max(size.X, size.Z) < HUGE and part.Position.Y + size.Y / 2 > focus.Y then
				table.insert(parts, part)
			end
		end
	end
	return parts
end

local function scenery(eye: Vector3, focus: Vector3, wanted)
	for _, part in standing(focus) do
		local half = part.Size / 2
		local spot = part.CFrame:PointToObjectSpace(eye)
		if (spot - spot:Max(-half):Min(half)).Magnitude < SCENERY then
			wanted[part] = true
			if not glassy[part] then
				paint(part, 1)
			end
		end
	end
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
				if not model:IsA("Model") then
					continue
				end
				local monster = name == "Monsters"
				local boss = monster and model:GetExtentsSize().Y > BOSS_HEIGHT
				local crowd = monster and not boss
				local hides
				if crowd then
					-- every glassy monster is a few draws of its own, too many for an old phone
					hides = not Detail.isLean() and blocks(model, eye, focus, CROWD.close, CROWD.behind)
				else
					hides = inFront(model, eye, focus)
				end
				if hides then
					wanted[model] = true
					if not glassy[model] then
						paint(model, if boss then BOSS_GLASS elseif crowd then CROWD.glass else 1)
					end
				end
			end
		end
	end
	if focus then
		scenery(workspace.CurrentCamera.CFrame.Position, focus, wanted)
	end
	for model in glassy do
		if not wanted[model] then
			paint(model, 0)
		end
	end
	glassy = wanted
end

return SeeThrough
