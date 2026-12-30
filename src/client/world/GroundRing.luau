-- A thin ring of light on the ground that fades out inwards: under a hero that a player became, and the reach of a hero.
local GroundRing = {}

local LINE = "rbxasset://textures/particles/forcefield_vortex_main.dds"
local CANVAS = 512
-- strokes in canvas pixels, from the bright line to the soft inner glow
local STROKES = { { 4, 0 }, { 11, 0.55 }, { 22, 0.8 }, { 38, 0.88 }, { 58, 0.92 }, { 84, 0.95 } }

local function stroke(parent, width, transparency, color)
	-- a stroke grows outwards, so the frame shrinks to keep every outer edge on the same circle
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(CANVAS - 8 - width * 2, CANVAS - 8 - width * 2)
	frame.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local line = Instance.new("UIStroke")
	line.Thickness = width
	line.Color = color
	line.Transparency = transparency
	line.Parent = frame
	frame.Parent = parent
end

-- strength multiplies the light; runes adds a turning circle of sparks, see GroundRing.turn.
function GroundRing.create(name: string, color: Color3, strength: number, runes: boolean?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(CANVAS, CANVAS)
	gui.LightInfluence = 0
	gui.Brightness = strength
	gui.Active = false
	gui.Parent = part
	for _, spec in STROKES do
		stroke(gui, spec[1], spec[2], color)
	end
	if runes then
		local image = Instance.new("ImageLabel")
		image.Name = "Runes"
		image.BackgroundTransparency = 1
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromScale(0.98, 0.98)
		image.Image = LINE
		image.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.4)
		image.Parent = gui
	end
	return part
end

function GroundRing.place(part: Part, position: Vector3, radius: number)
	part.Size = Vector3.new(radius * 2, 0.05, radius * 2)
	part.CFrame = CFrame.new(position)
end

function GroundRing.turn(part: Part, degrees: number)
	local face = part:FindFirstChild("Face")
	local runes = face and face:FindFirstChild("Runes")
	if runes then
		(runes :: ImageLabel).Rotation = degrees % 360
	end
end

return GroundRing
