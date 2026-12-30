-- Draws the icons of IconArt from small rotated frames, so the game needs no uploaded images. Everything is a
-- fraction of the icon's box, so any size works. A polygon becomes right triangles, using one triangle image
-- that ships with Roblox.
local Kit = require(script.Parent.Kit)
local IconArt = require(script.Parent.IconArt)

local Icons = {}

local TRIANGLE = "rbxasset://textures/ui/InspectMenu/gr-item-selector-triangle@2x.png" -- right angle at the top right
local GRID = 64
local OUTLINE = 2.5
local OVERLAP = 1.1 -- grid units; hides the hairline between two triangles
local RING_STEPS = 16
local WARM = Color3.fromRGB(255, 246, 224)

-- A piece is { image or round frame, x, y, width, height, rotation }, all but the rotation as fraction of the box.
type Piece = { any }
type Layer = { tone: string, pieces: { Piece }, outline: { Piece }? }

local function cross(a, b, c)
	return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
end

local function add(pieces, triangle, center, width, height, rotation)
	table.insert(
		pieces,
		{ triangle, center.X / GRID, center.Y / GRID, width / GRID, height / GRID, math.deg(rotation) }
	)
end

local function rightTriangle(pieces, p, corner, q)
	-- The image can only be turned, not flipped, so the legs have to follow each other clockwise.
	if cross(p, corner, q) < 0 then
		p, q = q, p
	end
	local along = corner - p
	local width, height = along.Magnitude, (q - corner).Magnitude
	if width > 0.05 and height > 0.05 then
		add(pieces, true, (p + q) / 2, width + OVERLAP, height + OVERLAP, math.atan2(along.Y, along.X))
	end
end

-- Any triangle is two right ones, split at the foot of the height on its longest side.
local function triangle(pieces, a, b, c)
	local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
	if bc >= ab and bc >= ca then
		a, b, c = b, c, a
	elseif ca >= ab and ca >= bc then
		a, b, c = c, a, b
	end
	local side = b - a
	local foot = a + side * ((c - a):Dot(side) / side:Dot(side))
	rightTriangle(pieces, a, foot, c)
	rightTriangle(pieces, c, foot, b)
end

-- Cuts ears off the polygon until nothing is left.
local function fill(pieces, points)
	points = table.clone(points)
	local area = 0
	for i, p in points do
		local q = points[i % #points + 1]
		area += p.X * q.Y - q.X * p.Y
	end
	local sign = if area < 0 then -1 else 1
	while #points > 3 do
		local cut
		for i, tip in points do
			local before, after = points[(i - 2) % #points + 1], points[i % #points + 1]
			if cross(before, tip, after) * sign <= 0 then
				continue
			end
			local free = true
			for _, other in points do
				if
					other ~= before
					and other ~= tip
					and other ~= after
					and cross(before, tip, other) * sign > 0
					and cross(tip, after, other) * sign > 0
					and cross(after, before, other) * sign > 0
				then
					free = false
					break
				end
			end
			if free then
				triangle(pieces, before, tip, after)
				cut = i
				break
			end
		end
		table.remove(points, cut or 1)
	end
	triangle(pieces, points[1], points[2], points[3])
end

local function disc(pieces, center, radius)
	add(pieces, false, center, radius * 2, radius * 2, 0)
end

local function line(pieces, points, width)
	for i = 2, #points do
		local side = points[i] - points[i - 1]
		local middle = (points[i] + points[i - 1]) / 2
		add(pieces, false, middle, side.Magnitude + width, width, math.atan2(side.Y, side.X))
	end
end

local function circle(center, radius)
	local points = {}
	for i = 0, RING_STEPS do
		local angle = 2 * math.pi * i / RING_STEPS
		points[i + 1] = center + Vector2.new(math.cos(angle), math.sin(angle)) * radius
	end
	return points
end

local function parse(text: string): Layer
	local words = string.split(text, " ")
	local verb, tone = words[1], words[2]
	local points, numbers = {}, {}
	for i = 3, #words do
		local x, y = string.match(words[i], "^(.+),(.+)$")
		if x then
			table.insert(points, Vector2.new(tonumber(x) :: number, tonumber(y) :: number))
		else
			table.insert(numbers, tonumber(words[i]) :: number)
		end
	end
	local pieces, outline = {}, nil
	local kind = string.lower(verb)
	if verb ~= kind then
		outline = {}
	end
	if kind == "fill" then
		fill(pieces, points)
		if outline then
			table.insert(points, points[1])
			line(outline, points, OUTLINE * 2)
		end
	elseif kind == "disc" then
		disc(pieces, points[1], numbers[1])
		if outline then
			disc(outline, points[1], numbers[1] + OUTLINE)
		end
	else
		if kind == "ring" then
			points = circle(points[1], numbers[2])
		end
		line(pieces, points, numbers[1])
		if outline then
			line(outline, points, numbers[1] + OUTLINE * 2)
		end
	end
	return { tone = tone, pieces = pieces, outline = outline }
end

local parsed: { [string]: { Layer } } = {}
local function layersOf(name: string): { Layer }
	local layers = parsed[name]
	if not layers then
		layers = {}
		for i, text in IconArt.icons[name][2] do
			layers[i] = parse(text)
		end
		parsed[name] = layers
	end
	return layers
end

local palette = {}
for tone, hex in IconArt.PALETTE do
	palette[tone] = Color3.fromHex(hex)
end

local MIDDLE = Vector2.new(0.5, 0.5)
local function draw(box, pieces: { Piece }, color)
	for _, piece in pieces do
		local size = UDim2.fromScale(piece[4], piece[5])
		local position = UDim2.fromScale(piece[2], piece[3])
		if piece[1] then
			Kit.make("ImageLabel", {
				AnchorPoint = MIDDLE,
				Position = position,
				Size = size,
				Rotation = piece[6],
				BackgroundTransparency = 1,
				Image = TRIANGLE,
				ImageColor3 = color,
				Parent = box,
			})
		else
			Kit.make("Frame", {
				AnchorPoint = MIDDLE,
				Position = position,
				Size = size,
				Rotation = piece[6],
				BackgroundColor3 = color,
				Parent = box,
			}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		end
	end
end

function Icons.has(name: string): boolean
	return IconArt.icons[name] ~= nil
end

-- props are Frame properties (Position, AnchorPoint, ZIndex, Parent, ...). color replaces the main colour.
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
	local main = color or Color3.fromHex(IconArt.icons[name][1])
	local tones = { m = main, l = main:Lerp(WARM, 0.35), d = main:Lerp(Kit.colors.ink, 0.42) }
	for _, layer in layersOf(name) do
		if layer.outline then
			draw(box, layer.outline, Kit.colors.ink)
		end
		draw(box, layer.pieces, tones[layer.tone] or palette[layer.tone])
	end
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
