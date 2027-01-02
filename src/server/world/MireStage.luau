-- Stage craft for the two biggest arenas (Blackwater Mire and the Sun Tombs). Their roads and pads use up most of
-- the part budget, so everything that is flat, far away or made of light hangs as beams, lights and emitters on one
-- invisible part. Only things with a real shape cost a part.
local Models = require(game:GetService("ReplicatedStorage").Shared.Models)
local Props = require(script.Parent.Props)

local Stage = {}
Stage.__index = Stage

local TEXTURES = "rbxasset://textures/particles/"
Stage.SMOKE = TEXTURES .. "smoke_main.dds"
Stage.FIRE = TEXTURES .. "fire_main.dds"
Stage.SPARK = TEXTURES .. "sparkles_main.dds"

-- size = the volume the weather of this arena falls or rises from, y its height
function Stage.new(ctx, size, y)
	local air = Props.part(ctx.parent, size, CFrame.new(0, y, 0), Color3.new(1, 1, 1))
	air.Name = "Air"
	air.Transparency = 1
	air.CastShadow = false
	return setmetatable({ ctx = ctx, air = air, sheets = 0 }, Stage)
end

-- A spot in the arena to hang a light, fire or smoke on.
function Stage:point(x, y, z)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(x, y, z) - self.air.Position
	attachment.Parent = self.air
	return attachment
end

function Stage:light(x, y, z, color, range, brightness)
	Props.glow(self:point(x, y, z), color, range, brightness)
end

-- A strip from one spot to another; `across` is the direction of its width.
function Stage:strip(from, to, across, width0, width1, color)
	local along = (to - from).Unit
	local function anchor(position)
		local attachment = self:point(position.X, position.Y, position.Z)
		attachment.CFrame = CFrame.fromMatrix(attachment.Position, along, across)
		return attachment
	end
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = anchor(from), anchor(to)
	beam.Width0, beam.Width1 = width0, width1
	beam.CurveSize0, beam.CurveSize1 = 0, 0
	beam.Segments = 1
	beam.FaceCamera = false
	beam.LightInfluence = 0
	beam.LightEmission = 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(0)
	beam.Parent = self.air
	return beam
end

-- A soft blotch on the ground, below path and pads. glow: how much it shines, for pools of light.
function Stage:stain(x, z, length, width, yaw, color, transparency, glow)
	self.sheets += 1
	local along = CFrame.Angles(0, math.rad(yaw), 0).RightVector
	-- the road starts at 0.075 and the pools at 0.04
	local centre = Vector3.new(x, 0.045 + self.sheets % 12 * 0.002, z)
	local half = along * length / 2
	local beam = self:strip(centre - half, centre + half, along:Cross(Vector3.yAxis), width, width, color)
	beam.Texture = Stage.SMOKE
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Transparency = NumberSequence.new(transparency)
	-- flat beams tie when they are sorted by distance
	beam.ZOffset = self.sheets * 0.002
	if glow then
		beam.Brightness = glow
		beam.LightEmission = 0.6
	end
	return beam
end

-- A veil that drifts over the ground: mist or blown sand.
function Stage:veil(x, y, z, length, width, yaw, color, transparency, speed)
	local along = CFrame.Angles(0, math.rad(yaw), 0).RightVector
	local centre = Vector3.new(x, y, z)
	local half = along * length / 2
	local beam = self:strip(centre - half, centre + half, along:Cross(Vector3.yAxis), width, width, color)
	beam.Texture = Stage.SMOKE
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 0.6
	beam.TextureSpeed = speed
	beam.Segments = 6
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, transparency),
		NumberSequenceKeypoint.new(0.7, transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.ZOffset = 0.5
	return beam
end

-- A mountain, dune or pyramid on the horizon that looks at the arena: a lit slope on the side of
-- `stage.sun` and a shaded one. `lean` moves the top. Each slope is a strip that runs along the ground and gets wider: its lower half stays below the ground.
function Stage:peak(x, z, width, height, lit, shaded, lean)
	local foot = Vector3.new(x, 0, z)
	local right = foot:Cross(-Vector3.yAxis).Unit
	local top = foot + right * (lean or 0) * width
	local sunny = if right:Dot(self.sun or -right) > 0 then 1 else -1
	for _, side in { -1, 1 } do
		local color = if side == sunny then lit else shaded
		local slope = self:strip(
			foot + right * side * width / 2,
			top - right * side * 0.2,
			Vector3.yAxis,
			0,
			height * 2,
			color
		)
		-- nearer ones cover the ones behind them
		slope.ZOffset = math.max(0, 40 - foot.Magnitude / 10)
	end
end

-- A bare trunk with two branches, for a dead forest in the mist.
function Stage:deadTree(x, z, height, color, rng)
	local lean = Vector3.new(rng:NextNumber(-0.16, 0.16), 1, rng:NextNumber(-0.16, 0.16)) * height
	local foot = Vector3.new(x, -0.5, z)
	local thick = height * 0.075
	local function limb(from, to, width0, width1)
		local beam = self:strip(from, to, (to - from).Unit:Cross(Vector3.zAxis).Unit, width0, width1, color)
		beam.FaceCamera = true
	end
	limb(foot, foot + lean, thick, thick * 0.2)
	for _, at in { 0.45, 0.68 } do
		local angle = rng:NextNumber(0, math.pi * 2)
		local reach = Vector3.new(math.cos(angle) * 0.24, 0.24, math.sin(angle) * 0.24) * height * (1.2 - at)
		limb(foot + lean * at, foot + lean * at + reach * 1.6, thick * 0.5, thick * 0.12)
	end
end

function Stage:emitter(parent, properties)
	return Props.emitter(parent or self.air, properties)
end

function Stage:fire(x, y, z, size, rate, from, to)
	return Props.emitter(self:point(x, y, z), {
		Texture = Stage.FIRE,
		Color = ColorSequence.new(from, to),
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

-- Colour over the texture; works once the library holds a Skin for the mesh (see Dressing.TINT).
local function paint(model, color)
	for _, part in model:GetDescendants() do
		local surface = part.Name == "Skin" and part:FindFirstChildOfClass("SurfaceAppearance")
		if surface then
			surface.Color = color
			surface.Parent = part.Parent
		end
	end
end

local function stretch(model, factor)
	local body = model:FindFirstChild("Body")
	if body then
		local height = body.Size.Y
		body.Size *= Vector3.new(1, factor, 1)
		body.CFrame += Vector3.new(0, height * (factor - 1) / 2, 0)
	end
end

-- items = { { key, x, z, yaw (0 faces the camera), scale, y } }
-- kinds[key] = { radius, height: at scale 1; tall: how much the mesh is stretched upwards,
--   tint: colour over a mesh that came out too bright,
--   other: { key, scale, colour } to use as long as the library misses this mesh }
-- One that would cover the path or a pad is left out with a warning.
function Stage:props(kinds, items)
	local layout, parent = self.ctx.layout, self.ctx.parent
	for _, item in items do
		local key, x, z, yaw, scale, y = item[1], item[2], item[3], item[4] or 0, item[5] or 1, item[6]
		local kind = kinds[key]
		local shadow = kind.height * scale > 6
		local cf = Props.at(x, z, yaw + 180, (y or 0) + self.ctx.lift(x, z))
		if not layout:isFree(x, z, kind.radius * scale, kind.height * scale) then
			warn(`{key} at {x},{z} does not fit`)
		else
			-- half the footprint: neighbours in a cluster may touch
			layout:reserve(x, z, kind.radius * scale * 0.5)
			local other = kind.other
			if Models.has("prop/" .. key) then
				local model = Models.place(parent, key, cf, scale, shadow)
				if kind.tall then
					stretch(model, kind.tall)
				end
				if kind.tint then
					paint(model, kind.tint)
				end
			elseif other and Models.has("prop/" .. other[1]) then
				paint(Models.place(parent, other[1], cf, scale * other[2], shadow), other[3])
			end
		end
	end
end

return Stage
