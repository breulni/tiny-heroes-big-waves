-- Small icons drawn from frames, so the game needs no uploaded images. All parts use scale, so any size works.
local Kit = require(script.Parent.Kit)

local Icons = {}

local ink = Kit.colors.ink
local white = Kit.colors.white

-- x, y is the centre and everything is a fraction of the icon. round 0.5 makes a circle.
local function part(parent, x, y, w, h, color, round: number?, rotation: number?): Frame
	return Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		Rotation = rotation or 0,
		BackgroundColor3 = color,
		Parent = parent,
	}, if round then { Kit.make("UICorner", { CornerRadius = UDim.new(round, 0) }) } else nil)
end

local function outline(frame: Frame, size: number, color: Color3?)
	Kit.stroke(color or ink, math.max(1.5, size / 16)).Parent = frame
end

local function ring(parent, x, y, w, h, color, size)
	local frame = part(parent, x, y, w, h, color, 0.5)
	frame.BackgroundTransparency = 1
	Kit.stroke(color, math.max(2, size * 0.11)).Parent = frame
end

-- Half of a turned square: a triangle pointing right, or left with rotation 135.
local function triangle(parent, x, y, side, color, rotation: number?)
	local frame = part(parent, x, y, side, side, color, nil, 45)
	Kit.make("UIGradient", {
		Rotation = rotation or -45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.499, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Parent = frame,
	})
end

local draw: { [string]: (Frame, number, Color3?) -> () } = {}

function draw.coin(box, size, color)
	local disc = part(box, 0.5, 0.5, 0.92, 0.92, color or Kit.colors.gold, 0.5)
	outline(disc, size)
	local face = part(disc, 0.5, 0.5, 0.56, 0.56, Color3.fromRGB(255, 221, 110), 0.5)
	outline(face, size, Color3.fromRGB(214, 146, 24))
end

-- A thick pentagram with a filled middle.
function draw.star(box, _, color)
	color = color or Color3.fromRGB(255, 176, 24)
	for k = 0, 4 do
		local angle = math.rad(-90 + 72 * (k + 1))
		part(
			box,
			0.5 + math.cos(angle) * 0.142,
			0.53 + math.sin(angle) * 0.142,
			0.84,
			0.12,
			color,
			nil,
			math.deg(angle) + 90
		)
	end
	part(box, 0.5, 0.53, 0.36, 0.36, color, 0.5)
end

function draw.ticket(box, size, color)
	local body = part(box, 0.5, 0.5, 0.94, 0.62, color or Kit.colors.green, 0.2, -18)
	outline(body, size)
	part(body, 0.7, 0.5, 0.07, 0.66, white)
	part(body, 0.36, 0.5, 0.28, 0.42, Kit.colors.gold, 0.5)
end

function draw.heart(box, _, color)
	color = color or Kit.colors.red
	part(box, 0.5, 0.56, 0.5, 0.5, color, nil, 45)
	part(box, 0.323, 0.383, 0.5, 0.5, color, 0.5)
	part(box, 0.677, 0.383, 0.5, 0.5, color, 0.5)
end

function draw.team(box, _, color)
	color = color or white
	part(box, 0.68, 0.3, 0.3, 0.3, color, 0.5)
	part(box, 0.72, 0.68, 0.42, 0.34, color, 0.4)
	part(box, 0.34, 0.34, 0.38, 0.38, color, 0.5)
	local body = part(box, 0.34, 0.76, 0.56, 0.4, color, 0.4)
	Kit.stroke(ink, 2).Parent = body
end

function draw.summon(box, _, color)
	color = color or white
	part(box, 0.42, 0.56, 0.18, 0.86, color, 0.5)
	part(box, 0.42, 0.56, 0.86, 0.18, color, 0.5)
	part(box, 0.42, 0.56, 0.38, 0.38, color, nil, 45)
	part(box, 0.82, 0.18, 0.24, 0.24, Kit.colors.gold, nil, 45)
end

function draw.shop(box, size, color)
	color = color or white
	ring(box, 0.5, 0.34, 0.38, 0.44, color, size)
	part(box, 0.5, 0.64, 0.82, 0.6, color, 0.2)
end

function draw.daily(box, _, color)
	color = color or white
	part(box, 0.35, 0.2, 0.28, 0.22, color, 0.5, 25)
	part(box, 0.65, 0.2, 0.28, 0.22, color, 0.5, -25)
	part(box, 0.5, 0.68, 0.74, 0.52, color, 0.1)
	part(box, 0.5, 0.39, 0.9, 0.2, color, 0.2)
	part(box, 0.5, 0.6, 0.16, 0.66, Kit.colors.gold)
end

function draw.pass(box, size, color)
	part(box, 0.34, 0.72, 0.22, 0.52, Kit.colors.red, nil, 28)
	part(box, 0.66, 0.72, 0.22, 0.52, Kit.colors.blue, nil, -28)
	local medal = part(box, 0.5, 0.4, 0.7, 0.7, color or white, 0.5)
	outline(medal, size)
	part(medal, 0.5, 0.5, 0.42, 0.42, Kit.colors.gold, 0.5)
end

function draw.endless(box, size, color)
	ring(box, 0.28, 0.5, 0.36, 0.36, color or white, size)
	ring(box, 0.72, 0.5, 0.36, 0.36, color or white, size)
end

function draw.play(box, _, color)
	triangle(box, 0.3, 0.5, 0.66, color or white)
end

function draw.speed(box, _, color)
	triangle(box, 0.14, 0.5, 0.52, color or white)
	triangle(box, 0.52, 0.5, 0.52, color or white)
end

function draw.leave(box, size, color)
	color = color or white
	local door = part(box, 0.32, 0.5, 0.42, 0.78, color, 0.1)
	door.BackgroundTransparency = 1
	Kit.stroke(color, math.max(2, size * 0.1)).Parent = door
	part(box, 0.58, 0.5, 0.42, 0.16, color)
	triangle(box, 0.72, 0.5, 0.34, color)
end

function draw.lock(box, size, color)
	color = color or Kit.colors.gold
	ring(box, 0.5, 0.33, 0.4, 0.46, color, size)
	local body = part(box, 0.5, 0.67, 0.76, 0.54, color, 0.2)
	outline(body, size)
	part(body, 0.5, 0.5, 0.2, 0.38, ink, 0.5)
end

-- A speaker with sound waves; muted shows a red bar through it.
local function speaker(box, color)
	part(box, 0.16, 0.5, 0.24, 0.36, color, 0.2)
	triangle(box, 0.36, 0.5, 0.56, color, 135)
end

function draw.sound(box, _, color)
	color = color or white
	speaker(box, color)
	part(box, 0.66, 0.5, 0.09, 0.34, color, 0.5)
	part(box, 0.86, 0.5, 0.09, 0.64, color, 0.5)
end

function draw.muted(box, _, color)
	speaker(box, color or white)
	part(box, 0.5, 0.5, 1.05, 0.14, Kit.colors.red, 0.5, 45)
end

function draw.check(box, _, color)
	color = color or Kit.colors.green
	part(box, 0.28, 0.6, 0.4, 0.2, color, 0.4, 45)
	part(box, 0.6, 0.5, 0.74, 0.2, color, 0.4, -48)
end

-- props are Frame properties (Position, AnchorPoint, ZIndex, Parent, ...).
function Icons.create(name: string, size: number, props: Kit.Props?, color: Color3?): Frame
	local p: Kit.Props = { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) }
	local parent
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			p[key] = value
		end
	end
	local box = Kit.make("Frame", p)
	draw[name](box, size, color)
	box.Parent = parent
	return box
end

-- Icon and one line of text, centred together (or left aligned). Returns the row and the label.
function Icons.row(
	props: Kit.Props,
	name: string,
	iconSize: number,
	labelProps: Kit.Props,
	align: Enum.HorizontalAlignment?
): (Frame, TextLabel)
	local p: Kit.Props = { BackgroundTransparency = 1 }
	for key, value in props do
		p[key] = value
	end
	local row = Kit.make("Frame", p, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = align or Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
	})
	Icons.create(name, iconSize, { LayoutOrder = 1, Parent = row })
	labelProps.LayoutOrder = 2
	labelProps.TextWrapped = false
	labelProps.AutomaticSize = Enum.AutomaticSize.X
	labelProps.Size = UDim2.fromScale(0, 1)
	labelProps.Parent = row
	return row, Kit.label(labelProps)
end

-- Puts an icon left of a button's own text. Padding moves the text and also shifts children, hence the offset.
function Icons.onButton(button: TextButton, name: string, iconSize: number, color: Color3?): Frame
	local pad = iconSize + 8
	Kit.make("UIPadding", { PaddingLeft = UDim.new(0, pad), Parent = button })
	local gloss = button:FindFirstChild("Gloss") :: Frame?
	if gloss then
		gloss.Position += UDim2.fromOffset(-pad, 0)
		gloss.Size += UDim2.fromOffset(pad, 0)
	end
	return Icons.create(name, iconSize, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10 - pad, 0.5, -2),
		Parent = button,
	}, color)
end

return Icons
