-- Things that stay for a while: thin rings on the ground, little signs over heads and plain parts. All of them are
-- pooled: take one, set it up, and give it back with drop when it is done.
local Detail = require(script.Parent.Detail)
local Effects = require(script.Parent.Effects)

local Signs = {}

local V2, V3 = Vector2.new, Vector3.new
local CANVAS = 256
local INK = Color3.fromRGB(14, 15, 22)
local FLAT = CFrame.Angles(0, 0, math.pi / 2)

local free = {} -- [kind] = { item }
local kindOf = setmetatable({}, { __mode = "k" }) -- [item] = kind, only while it is in use

local function bare(shape: string): Part
	local part = Instance.new("Part")
	part.Name = "Sign"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Shape = Enum.PartType[shape]
	return part
end

local function take(kind: string, make: () -> any): any
	local list = free[kind]
	local item = list and table.remove(list)
	item = item or make()
	kindOf[item] = kind
	return item
end

-- Safe to call twice, and with nil.
function Signs.drop(item: any)
	local kind = item and kindOf[item]
	if not kind then
		return
	end
	kindOf[item] = nil
	if item:IsA("BillboardGui") then
		item.Adornee = nil
	end
	item.Parent = nil
	free[kind] = free[kind] or {}
	table.insert(free[kind], item)
end

-- A part of the given shape ("Block", "Cylinder", "Wedge", "CornerWedge"). The caller sets Size and CFrame.
function Signs.part(shape: string, color: Color3, material: Enum.Material, transparency: number): Part
	local part = take(shape, function()
		return bare(shape)
	end)
	part.Color, part.Material, part.Transparency = color, material, transparency
	part.Parent = Effects.folder()
	return part
end

-- A single thin circle of light lying on the ground.
function Signs.ring(color: Color3, thickness: number?): Part
	local part = take("ring", function()
		local made = bare("Block")
		made.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Face"
		gui.Face = Enum.NormalId.Top
		gui.CanvasSize = V2(CANVAS, CANVAS)
		gui.LightInfluence = 0
		gui.Brightness = 1.4
		gui.Active = false
		gui.Parent = made
		local frame = Instance.new("Frame")
		frame.Name = "Circle"
		frame.AnchorPoint = V2(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.BackgroundTransparency = 1
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = frame
		local line = Instance.new("UIStroke")
		line.Name = "Line"
		line.Parent = frame
		frame.Parent = gui
		return made
	end)
	local frame = (part :: any).Face.Circle
	local width = thickness or 14
	frame.Size = UDim2.fromOffset(CANVAS - 4 - width * 2, CANVAS - 4 - width * 2)
	frame.Line.Thickness = width
	frame.Line.Color = color
	part.Parent = Effects.folder()
	return part
end

-- Lays a ring (or anything flat) of this radius at a spot.
function Signs.lay(part: BasePart, position: Vector3, radius: number)
	if part.Size.X ~= radius * 2 then
		part.Size = V3(radius * 2, 0.05, radius * 2)
	end
	part.CFrame = CFrame.new(position)
end

-- A flat round disc: a cylinder lying down.
function Signs.disc(part: BasePart, position: Vector3, radius: number)
	part.Size = V3(0.05, radius * 2, radius * 2)
	part.CFrame = CFrame.new(position) * FLAT
end

local function piece(parent, x, y, w, h, turn)
	local frame = Instance.new("Frame")
	frame.Name = "Piece"
	frame.AnchorPoint = V2(0.5, 0.5)
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.Rotation = turn or 0
	frame.BorderSizePixel = 0
	frame.Parent = parent
	if Detail.isLean() then
		return frame -- without edges a whole sign is one draw instead of six
	end
	local line = Instance.new("UIStroke")
	line.Color = INK
	line.Thickness = 1
	line.Parent = frame
	return frame
end

-- x, y, width, height and turn of the bars that make up each sign
local SHAPES = {
	shield = { { 0.5, 0.52, 0.46, 0.46, 45 }, { 0.5, 0.34, 0.66, 0.4 } },
	broken = { { 0.3, 0.46, 0.3, 0.62, -16 }, { 0.72, 0.56, 0.3, 0.62, 16 }, { 0.5, 0.5, 0.08, 0.8, 30 } },
	arrow = { { 0.5, 0.3, 0.18, 0.44 }, { 0.34, 0.66, 0.44, 0.17, 45 }, { 0.66, 0.66, 0.44, 0.17, -45 } },
}

-- A sign of `size` studs that floats `height` studs above what it is tied to.
function Signs.badge(
	kind: string,
	color: Color3,
	adornee: Instance?,
	height: number,
	size: number
): BillboardGui
	local gui = take("badge_" .. kind, function()
		local made = Instance.new("BillboardGui")
		made.Name = "Badge"
		made.AlwaysOnTop = true
		made.LightInfluence = 0
		made.ResetOnSpawn = false
		for _, bar in SHAPES[kind] do
			piece(made, unpack(bar))
		end
		return made
	end)
	for _, child in gui:GetChildren() do
		if child:IsA("Frame") then
			child.BackgroundColor3 = color
		end
	end
	gui.Size = UDim2.new(size, 6, size, 6)
	gui.StudsOffsetWorldSpace = V3(0, height, 0)
	gui.Adornee = adornee :: any
	gui.Parent = Effects.folder()
	return gui
end

return Signs
