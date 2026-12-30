-- Painting with frames: glow, smoke, embers, mountains. Everything the full screen menus use as scenery.
-- The images ship with every Roblox client, so nothing has to be uploaded or downloaded.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Kit)

local Scene = {}

local PARTICLES = "rbxasset://textures/particles/"
local IMAGES = {
	glow = "explosion01_implosion_main.dds", -- the light itself fills the middle half
	ring = "explosion01_shockwave_main.dds",
	smoke = "smoke_main.dds",
	fire = "explosion01_core_main.dds",
	spark = "sparkles_main.dds",
}
local CENTRE = Vector2.new(0.5, 0.5)

function Scene.image(name: string, props: Kit.Props): ImageLabel
	local p: Kit.Props = {
		Name = name,
		BackgroundTransparency = 1,
		Image = PARTICLES .. IMAGES[name],
		AnchorPoint = CENTRE,
	}
	for key, value in props do
		p[key] = value
	end
	return Kit.make("ImageLabel", p)
end

-- Endless tween that the engine runs by itself. Does nothing for players who asked for less motion.
function Scene.loop(instance: Instance, time: number, goal, reverses: boolean?, delay: number?)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local style = if reverses then Enum.EasingStyle.Sine else Enum.EasingStyle.Linear
	local info = TweenInfo.new(time, style, Enum.EasingDirection.InOut, -1, reverses == true, delay or 0)
	TweenService:Create(instance, info, goal):Play()
end

-- One tween that jumps to its end when motion is reduced.
function Scene.tween(instance: Instance, time: number, goal, style: Enum.EasingStyle?, direction: any?)
	if GuiService.ReducedMotionEnabled then
		for key, value in goal do
			(instance :: any)[key] = value
		end
		return
	end
	local info = TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	TweenService:Create(instance, info, goal):Play()
end

-- Fills the real screen, also behind the top bar and beside a notch, and takes the taps.
function Scene.bleed(root: Instance, color: Color3?): TextButton
	return Kit.backdrop({
		Name = "Bleed",
		Size = UDim2.new(1, 500, 1, 300),
		BackgroundColor3 = color or Kit.colors.ink,
		BackgroundTransparency = 0,
		ZIndex = 0,
		Parent = root,
	})
end

-- props are Frame properties; colours run from the top (or left with Rotation = 0) to the bottom.
function Scene.gradient(props: Kit.Props, colors: { Color3 }, fades: { number }?, rotation: number?): Frame
	local points, alpha = {}, {}
	for i, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), color))
	end
	for i, value in fades or { 0, 0 } do
		table.insert(alpha, NumberSequenceKeypoint.new((i - 1) / (#(fades or { 0, 0 }) - 1), value))
	end
	local p: Kit.Props = { BackgroundColor3 = Kit.colors.white, Size = UDim2.fromScale(1, 1) }
	for key, value in props do
		p[key] = value
	end
	return Kit.make("Frame", p, {
		Kit.make("UIGradient", {
			Rotation = rotation or 90,
			Color = if #points == 1 then ColorSequence.new(colors[1]) else ColorSequence.new(points),
			Transparency = NumberSequence.new(alpha),
		}),
	})
end

-- Darkens the edges, so the eye goes to the middle.
function Scene.vignette(parent: Instance, strength: number, zindex: number?)
	local ink = { Kit.colors.ink }
	local edge = 1 - strength
	Scene.gradient({ Size = UDim2.fromScale(1, 0.4), ZIndex = zindex, Parent = parent }, ink, { edge, 1 })
	Scene.gradient({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.45),
		ZIndex = zindex,
		Parent = parent,
	}, ink, { 1, edge })
end

-- Fine beams of light around a point, uneven like the real thing, turning very slowly.
function Scene.beams(parent: Instance, position: UDim2, color: Color3, size: number, zindex: number?): Frame
	local holder = Kit.make("Frame", {
		Name = "Beams",
		BackgroundTransparency = 1,
		AnchorPoint = CENTRE,
		Position = position,
		Size = UDim2.fromOffset(size, size),
		ZIndex = zindex or 0,
		Parent = parent,
	})
	local random = Random.new(5)
	for i = 1, 22 do
		local angle = (i + random:NextNumber(-0.35, 0.35)) / 22 * math.pi * 2
		local length = random:NextNumber(0.3, 0.5)
		local beam = Scene.gradient({
			AnchorPoint = CENTRE,
			Position = UDim2.fromScale(
				0.5 + math.cos(angle) * length / 2,
				0.5 + math.sin(angle) * length / 2
			),
			Size = UDim2.new(length, 0, 0, random:NextNumber(5, 30)),
			Rotation = math.deg(angle),
			Parent = holder,
		}, { color }, { random:NextNumber(0.45, 0.75), 0.8, 1 }, 0)
		beam.Name = "Beam"
	end
	Scene.loop(holder, 60, { Rotation = 360 })
	return holder
end

-- Thin gold line that fades out at both ends.
function Scene.rule(props: Kit.Props, color: Color3?): Frame
	props.Size = props.Size or UDim2.new(1, 0, 0, 2)
	return Scene.gradient(props, { color or Kit.colors.edge }, { 1, 0, 1 }, 0)
end

-- Sparks that drift up from the bottom edge of the parent.
function Scene.embers(parent: Instance, count: number, color: Color3?, zindex: number?)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local random = Random.new(count)
	for i = 1, count do
		local x = random:NextNumber(0.02, 0.98)
		local size = random:NextInteger(3, 7)
		local ember = Kit.make("Frame", {
			Name = "Ember",
			BackgroundColor3 = color or Kit.colors.orange,
			Position = UDim2.fromScale(x, 1.02),
			Size = UDim2.fromOffset(size, size),
			Rotation = 45,
			ZIndex = zindex,
			Parent = parent,
		})
		Scene.loop(ember, random:NextNumber(5, 10), {
			Position = UDim2.fromScale(x + random:NextNumber(-0.08, 0.08), random:NextNumber(0, 0.45)),
			BackgroundTransparency = 1,
			Rotation = 300,
		}, false, i * 0.35)
	end
end

-- A right triangle: the filled part below the line from corner to corner. The gradient has to follow the
-- diagonal, so the size is in pixels.
function Scene.slope(
	parent: Instance,
	position: UDim2,
	width: number,
	height: number,
	rising: boolean,
	light: Color3,
	dark: Color3,
	zindex: number?
): Frame
	local angle = math.deg(math.atan2(width, height))
	return Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.white,
		Position = position,
		Size = UDim2.fromOffset(width, height),
		ZIndex = zindex,
		Parent = parent,
	}, {
		Kit.make("UIGradient", {
			Rotation = if rising then angle else 180 - angle,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, light),
				ColorSequenceKeypoint.new(0.5, light),
				ColorSequenceKeypoint.new(1, dark),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.496, 1),
				NumberSequenceKeypoint.new(0.504, 0),
				NumberSequenceKeypoint.new(1, 0),
			}),
		}),
	})
end

-- A mountain with a lit and a dark side. x is a share of the parent, foot the share where it stands.
function Scene.peak(
	parent: Instance,
	x: number,
	foot: number,
	width: number,
	height: number,
	light: Color3,
	dark: Color3,
	base: Color3,
	zindex: number?
)
	local left = math.floor(width * 0.44)
	Scene.slope(parent, UDim2.new(x, -left, foot, -height), left, height, true, light, base, zindex)
	Scene.slope(parent, UDim2.new(x, 0, foot, -height), width - left, height, false, dark, base, zindex)
end

-- Small skull, for conquered difficulties.
function Scene.skull(size: number, color: Color3, props: Kit.Props): Frame
	local p: Kit.Props = { Name = "Skull", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) }
	for key, value in props do
		p[key] = value
	end
	local box = Kit.make("Frame", p)
	local function bit(x, y, w, h, tint, round)
		Kit.make("Frame", {
			AnchorPoint = CENTRE,
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
			BackgroundColor3 = tint,
			Parent = box,
		}, if round then { Kit.make("UICorner", { CornerRadius = UDim.new(round, 0) }) } else nil)
	end
	bit(0.5, 0.42, 0.86, 0.72, color, 0.45)
	bit(0.5, 0.78, 0.5, 0.36, color, 0.2)
	bit(0.31, 0.46, 0.24, 0.26, Kit.colors.ink, 0.5)
	bit(0.69, 0.46, 0.24, 0.26, Kit.colors.ink, 0.5)
	bit(0.5, 0.64, 0.1, 0.12, Kit.colors.ink)
	bit(0.42, 0.88, 0.05, 0.18, Kit.colors.ink)
	bit(0.58, 0.88, 0.05, 0.18, Kit.colors.ink)
	return box
end

return Scene
