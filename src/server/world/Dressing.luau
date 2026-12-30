-- Shared set dressing for the dark fantasy arenas: mesh props on fixed spots, soft stains and light pools on the
-- ground, fire, smoke, birds and northern lights.
local Models = require(game:GetService("ReplicatedStorage").Shared.Models)
local Props = require(script.Parent.Props)

local Dressing = {}

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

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
			Models.place(ctx.parent, key, Props.at(x, z, yaw + 180, y), scale, foot[2] * scale > 6)
		end
	end
end

-- Far crags and trees behind the playfield. No layout check, no shadow.
function Dressing.backdrop(ctx, items)
	for _, item in items do
		if Models.has("prop/" .. item[1]) then
			local cf = Props.at(item[2], item[3], item[4], item[6] or 0)
			Models.place(ctx.parent, item[1], cf, item[5], false)
		end
	end
end

-- A soft edged blotch on the ground, below path and pads: mud, ash, moss, or a pool of light.
function Dressing.stain(ctx, x, z, width, depth, color, transparency, yaw)
	ctx.stains = (ctx.stains or 0) + 1
	local size = Vector3.new(width, 0.05, depth)
	local lift = 0.002 + ctx.stains % 20 * 0.002
	local sheet = Props.part(ctx.ground, size, Props.at(x, z, yaw or 0, lift - 0.025), color)
	sheet.Transparency = 1
	sheet.CastShadow = false
	local decal = Instance.new("Decal")
	decal.Texture = SMOKE
	decal.Face = Enum.NormalId.Top
	decal.Color3 = color
	decal.Transparency = transparency or 0.3
	decal.Parent = sheet
	return sheet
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
	Dressing.stain(ctx, x, z, 15, 15, rgb(255, 120, 40), 0.45)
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

-- Upright curtains of light that fade at the foot and the top. bands = { { x, z, width, height, yaw, color } }
function Dressing.aurora(parent, bottom, bands)
	for _, band in bands do
		local cf = Props.at(band[1], band[2], band[5], bottom)
		local sheet = hub(parent, cf)
		sheet.Name = "Aurora"
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		-- the ribbon runs from low to high and is as wide as the attachments' Z axis allows
		local up = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis, Vector3.xAxis)
		low.CFrame = up
		high.CFrame = up + Vector3.new(0, band[4], 0)
		low.Parent, high.Parent = sheet, sheet
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Width0, beam.Width1 = band[3], band[3] * 1.15
		beam.Segments = 1
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Texture = SMOKE
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.Color = ColorSequence.new(band[6], band[7])
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(0.25, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Parent = sheet
	end
end

-- Neon ember or lamp core.
function Dressing.core(parent, cf, size, color)
	local part = Props.part(parent, size, cf, color, NEON)
	part.CastShadow = false
	return part
end

return Dressing
