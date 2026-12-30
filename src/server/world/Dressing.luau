-- Shared set dressing for the dark fantasy arenas: mesh props on fixed spots, soft stains and light pools on the
-- ground, fire, smoke, birds and northern lights.
local Models = require(game:GetService("ReplicatedStorage").Shared.Models)
local Props = require(script.Parent.Props)

local Dressing = {}

local rgb = Color3.fromRGB
local TEXTURES = "rbxasset://textures/"
local SMOKE = TEXTURES .. "particles/smoke_main.dds"
local SCORCH = TEXTURES .. "particles/explosion01_core_main.dds"

-- Footprint radius and height per prop at scale 1, for the layout rules.
Dressing.FOOTPRINT = {
	Banner = { 1, 5.1 },
	Barrels = { 2.2, 4 },
	Brazier = { 1.4, 4.1 },
	Cart = { 2.6, 5 },
	DarkOak = { 4.2, 13 },
	DarkPine = { 3, 11.2 },
	DeadTree = { 3, 14 },
	Fence = { 1.6, 4 },
	Graves = { 2.2, 4 },
	HarborHouse = { 6.4, 11.6 },
	House1 = { 5.3, 16 },
	House2 = { 6.6, 12 },
	IceSpikes = { 3.7, 7.7 },
	Lighthouse = { 5.5, 21.5 },
	Rocks = { 2.4, 5 },
	Shipwreck = { 5, 12.7 },
	SnowPine = { 3, 9.2 },
	SnowRocks = { 3, 5 },
	Statue = { 2.8, 14 },
	Tower = { 5, 13.6 },
	WhaleBones = { 3.8, 6.4 },
	Windmill = { 6.5, 20.6 },
}

-- Colour over the texture, for the meshes that came out too bright. Works once the library holds a Skin for them.
Dressing.TINT = {
	Banner = rgb(150, 120, 120),
	Fence = rgb(140, 120, 110),
	Graves = rgb(120, 118, 130),
	HarborHouse = rgb(190, 190, 205),
	SnowPine = rgb(170, 188, 215),
}

local function put(parent, key, cframe, scale, shadow)
	local model = Models.place(parent, key, cframe, scale, shadow)
	local tint = Dressing.TINT[key]
	if tint then
		for _, part in model:GetDescendants() do
			local surface = part.Name == "Skin" and part:FindFirstChildOfClass("SurfaceAppearance")
			if surface then
				surface.Color = tint
				surface.Parent = part.Parent
			end
		end
	end
	return model
end

function Dressing.fits(layout, item)
	local foot = Dressing.FOOTPRINT[item[1]]
	local scale = item[5] or 1
	return layout:isFree(item[2], item[3], foot[1] * scale, foot[2] * scale)
end

-- items = { { key, x, z, yaw, scale, y } }, yaw 0 faces the camera. One that would cover the path or a pad is left
-- out with a warning. Small things cast no shadow.
function Dressing.props(ctx, items)
	for _, item in items do
		local key, x, z, yaw, scale, y = item[1], item[2], item[3], item[4] or 0, item[5] or 1, item[6]
		local foot = Dressing.FOOTPRINT[key]
		if not Dressing.fits(ctx.layout, item) then
			warn(`{key} at {x},{z} does not fit`)
		elseif Models.has("prop/" .. key) then
			-- half the footprint: neighbours in a cluster may touch, scattered things may not land inside
			ctx.layout:reserve(x, z, foot[1] * scale * 0.5)
			put(ctx.parent, key, Props.at(x, z, yaw + 180, y), scale, foot[2] * scale > 6)
		end
	end
end

-- Far crags and trees behind the playfield. No layout check, no shadow.
function Dressing.backdrop(ctx, items)
	for _, item in items do
		if Models.has("prop/" .. item[1]) then
			local cf = Props.at(item[2], item[3], item[4], item[6] or 0)
			put(ctx.parent, item[1], cf, item[5], false)
		end
	end
end

-- A soft edged blotch on the ground, below path and pads: mud, ash, moss, or a pool of light. A colour above 1
-- glows, a dark one needs the denser scorch texture.
function Dressing.stain(ctx, x, z, width, depth, color, transparency, yaw)
	ctx.stains = (ctx.stains or 0) + 1
	local size = Vector3.new(width, 0.05, depth)
	local lift = 0.002 + ctx.stains % 24 * 0.002
	local sheet = Props.part(ctx.ground, size, Props.at(x, z, yaw or 0, lift - 0.025), Color3.new())
	sheet.Transparency = 1
	sheet.CastShadow = false
	local decal = Instance.new("Decal")
	decal.Texture = if color.R + color.G + color.B < 0.6 then SCORCH else SMOKE
	decal.Face = Enum.NormalId.Top
	decal.Color3 = color
	decal.Transparency = transparency or 0
	decal.Parent = sheet
	return sheet
end

-- Bare ground in another material. Turned slabs over each other give it a ragged outline.
function Dressing.ground(ctx, x, z, width, depth, color, material)
	for i = 0, 2 do
		ctx.slabs = (ctx.slabs or 0) + 1
		local yaw = (x * 7 + z * 3 + i * 61) % 180
		local size = Vector3.new(width * (1 - i * 0.12), 0.1, depth * (0.8 + i * 0.1))
		local shift = CFrame.new(math.sin(yaw) * width * 0.1, 0, math.cos(yaw) * depth * 0.1)
		local turn = CFrame.Angles(0, math.rad(yaw % 50 - 25), 0)
		local top = 0.001 + ctx.slabs % 40 * 0.0008
		Props.part(ctx.ground, size, Props.at(x, z, 0, top - 0.05) * shift * turn, color, material).CastShadow =
			false
	end
end

-- A boulder of three tilted blocks, sunk into the ground.
function Dressing.crag(parent, x, z, size, color, material, shadow)
	local seed = math.floor(x * 13 + z * 7)
	for i = 0, 2 do
		local angle = seed + i * 2.3
		local s = size * (1 - i * 0.24)
		local cf = Props.at(x + math.cos(angle) * i * size * 0.42, z + math.sin(angle) * i * size * 0.42)
			* CFrame.new(0, s * 0.18, 0)
			* CFrame.Angles(math.rad(14 + i * 9), angle, math.rad(24 - i * 17))
		local shade = color:Lerp(Color3.new(), i * 0.14)
		Props.part(parent, Vector3.new(s, s * 0.95, s * 0.8), cf, shade, material).CastShadow = shadow == true
	end
end

-- A far mountain: two steep pyramids of four corner wedges.
function Dressing.peak(parent, x, z, width, height, color, material)
	for i = 0, 1 do
		local w, h = width * (1 - i * 0.35), height * (1 - i * 0.4)
		local base = Props.at(x + i * width * 0.42, z + i * 8, x * 3 + i * 35)
		for turn = 0, 3 do
			local half = Vector3.new(w / 2, h, w / 2)
			local cf = base * CFrame.Angles(0, math.rad(90 * turn), 0) * CFrame.new(-w / 4, h / 2 - 2, w / 4)
			Props.wedge(parent, half, cf, color, material, "CornerWedgePart").CastShadow = false
		end
	end
end

local function hub(parent, cf, size)
	local part = Props.part(parent, size or Vector3.one, cf, Color3.new(1, 1, 1))
	part.Transparency = 1
	part.CastShadow = false
	return part
end
Dressing.hub = hub

function Dressing.light(parent, cf, color, range, brightness)
	local source = hub(parent, cf)
	Props.glow(source, color, range, brightness)
	return source
end

function Dressing.fire(parent, cf, size, rate)
	return Props.emitter(hub(parent, cf, Vector3.new(size, 0.4, size)), {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new(rgb(255, 196, 96), rgb(255, 70, 20)),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * 0.7),
			NumberSequenceKeypoint.new(0.3, size),
			NumberSequenceKeypoint.new(1, size * 0.15),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.2, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		LightEmission = 0.9,
		LightInfluence = 0,
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = rate,
		Speed = NumberRange.new(size * 1.2, size * 2),
		SpreadAngle = Vector2.new(8, 8),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
	})
end

-- A tall column that leans with the wind.
function Dressing.smoke(parent, cf, size, color, rate)
	return Props.emitter(hub(parent, cf), {
		Texture = SMOKE,
		Color = ColorSequence.new(color),
		Size = NumberSequence.new(size, size * 3.2),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(5, 7),
		Rate = rate,
		Speed = NumberRange.new(4, 5.5),
		SpreadAngle = Vector2.new(9, 9),
		Acceleration = Vector3.new(1.4, 0, -0.5),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-14, 14),
	})
end

-- Embers in the bowl and a pool of light at the foot.
function Dressing.brazier(ctx, x, z, scale)
	local item = { "Brazier", x, z, x * 7, scale }
	if not Dressing.fits(ctx.layout, item) then
		warn(`brazier at {x},{z} does not fit`)
		return nil
	end
	Dressing.props(ctx, { item })
	Dressing.stain(ctx, x, z, 15, 15, Color3.new(2.4, 0.9, 0.3), 0.45)
	return Props.at(x, z, 0, 3.9 * scale)
end

-- Birds circling a point: one group that the client turns.
function Dressing.crows(parent, cf, radius, count, speed)
	local flock = Props.motion(parent, "spin", speed, 0.8)
	flock.PrimaryPart = hub(flock, cf)
	for i = 1, count do
		local angle = i / count * math.pi * 2 + i % 3 * 0.35
		local away = radius * (0.75 + i % 4 * 0.14)
		local at = cf * CFrame.Angles(0, angle, 0) * CFrame.new(away, i % 3 * 1.7, 0)
		for _, side in { -1, 1 } do
			local wing = at * CFrame.Angles(0, 0, math.rad(side * 24)) * CFrame.new(side * 0.8, 0, side * 0.1)
			local size = Vector3.new(0.12, 1.6, 0.9)
			local blade = wing * CFrame.Angles(0, 0, math.rad(side * -90))
			Props.wedge(flock, size, blade, rgb(12, 12, 18)).CastShadow = false
		end
	end
end

-- A curtain of light that hangs in the sky, waving along its length. ribbon = { x, z, y, length, height, yaw, bend,
-- colour, colour }
function Dressing.aurora(parent, ribbon)
	local x, z, y, length, height, yaw, bend = table.unpack(ribbon, 1, 7)
	local sheet = hub(parent, Props.at(x, z, yaw, y))
	sheet.Name = "Aurora"
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	local upright = CFrame.Angles(math.rad(90), 0, 0)
	from.CFrame = CFrame.new(-length / 2, 0, 0) * CFrame.Angles(0, math.rad(bend), 0) * upright
	to.CFrame = CFrame.new(length / 2, 0, 0) * CFrame.Angles(0, math.rad(bend), 0) * upright
	from.Parent, to.Parent = sheet, sheet
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = from, to
	beam.Width0, beam.Width1 = height, height * 0.8
	beam.Segments = 12
	beam.CurveSize0, beam.CurveSize1 = length * 0.4, length * 0.4
	beam.Texture = TEXTURES .. "gradient.png"
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(ribbon[8], ribbon[9])
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.35),
		NumberSequenceKeypoint.new(0.55, 0.6),
		NumberSequenceKeypoint.new(0.75, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Parent = sheet
end

return Dressing
