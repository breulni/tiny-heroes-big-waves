-- A magic circle drawn from lines: two rings with runes and a six pointed star, turning against each other.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Kit = require(script.Parent.Kit)

local RuneCircle = {}

local CENTRE = Vector2.new(0.5, 0.5)
local RUNES = 10
-- Strokes of a rune in its own box: x, y, length, rotation.
local GLYPHS = {
	{ { 0.3, 0.5, 1, 90 }, { 0.55, 0.3, 0.6, 40 }, { 0.55, 0.62, 0.6, 40 } },
	{ { 0.5, 0.5, 1, 90 }, { 0.5, 0.35, 0.8, -35 } },
	{ { 0.28, 0.5, 1, 90 }, { 0.72, 0.5, 1, 90 }, { 0.5, 0.5, 0.65, 45 } },
	{ { 0.5, 0.5, 1, 90 }, { 0.32, 0.25, 0.55, -45 }, { 0.68, 0.25, 0.55, 45 } },
	{ { 0.36, 0.3, 0.7, 55 }, { 0.36, 0.7, 0.7, -55 }, { 0.7, 0.5, 1, 90 } },
}

local function group(parent: Instance, name: string): Frame
	return Kit.make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = CENTRE,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = parent,
	})
end

-- props are Frame properties, `size` the diameter in design pixels.
function RuneCircle.create(props: Kit.Props, size: number, color: Color3)
	local p: Kit.Props = {
		Name = "RuneCircle",
		BackgroundTransparency = 1,
		AnchorPoint = CENTRE,
		Size = UDim2.fromOffset(size, size),
	}
	for key, value in props do
		p[key] = value
	end
	local frame = Kit.make("Frame", p)
	local outer, inner = group(frame, "Outer"), group(frame, "Inner")
	local painted: { { any } } = {} -- { instance, property }
	local thin = math.max(2, size / 150)

	local function ring(parent, diameter: number, thickness: number)
		local circle = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = CENTRE,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(diameter, diameter),
			Parent = parent,
		}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		local stroke = Kit.stroke(color, thickness)
		stroke.Parent = circle
		table.insert(painted, { stroke, "Color" })
	end
	local function line(parent, x: number, y: number, length: number, rotation: number, thickness: number)
		local stroke = Kit.make("Frame", {
			AnchorPoint = CENTRE,
			Position = UDim2.fromScale(x, y),
			Size = UDim2.new(length, 0, 0, thickness),
			Rotation = rotation,
			BackgroundColor3 = color,
			Parent = parent,
		})
		table.insert(painted, { stroke, "BackgroundColor3" })
	end

	ring(outer, 1, thin * 1.6)
	ring(outer, 0.82, thin)
	ring(inner, 0.78, thin)
	ring(inner, 0.4, thin * 1.4)
	for i = 0, 5 do
		-- Sides of two triangles inside the second ring.
		local angle = math.rad(i * 60 + 30)
		line(
			inner,
			0.5 + math.cos(angle) * 0.195,
			0.5 + math.sin(angle) * 0.195,
			0.675,
			math.deg(angle) + 90,
			thin
		)
	end
	for i = 1, RUNES do
		local angle = i / RUNES * math.pi * 2
		local box = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = CENTRE,
			Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.455, 0.5 + math.sin(angle) * 0.455),
			Size = UDim2.fromScale(0.055, 0.06),
			Rotation = math.deg(angle) + 90,
			Parent = outer,
		})
		for _, stroke in GLYPHS[(i - 1) % #GLYPHS + 1] do
			line(box, stroke[1], stroke[2], stroke[3], stroke[4], thin * 1.3)
		end
	end

	local circle = { frame = frame }
	local running = {}

	local function turn(target: Frame, info: TweenInfo, degrees: number)
		local tween = TweenService:Create(target, info, { Rotation = target.Rotation + degrees })
		table.insert(running, tween)
		tween:Play()
	end

	function circle.stop()
		for _, tween in running do
			tween:Cancel()
		end
		table.clear(running)
	end
	function circle.idle()
		circle.stop()
		if not GuiService.ReducedMotionEnabled then
			local info = TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
			turn(outer, info, 360)
			turn(inner, info, -360)
		end
	end
	-- Faster and faster until the time is up.
	function circle.spinUp(time: number)
		circle.stop()
		if not GuiService.ReducedMotionEnabled then
			local info = TweenInfo.new(time, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)
			turn(outer, info, 700)
			turn(inner, info, -900)
		end
	end
	function circle.color(value: Color3, time: number)
		for _, item in painted do
			TweenService:Create(item[1], TweenInfo.new(time), { [item[2]] = value }):Play()
		end
	end
	return circle
end

return RuneCircle
