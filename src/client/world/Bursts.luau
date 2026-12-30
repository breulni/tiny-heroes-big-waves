-- Pooled particle bursts. Every look has a handful of emitters that take turns, so firing one creates nothing.
-- Particles stay where they were born, so an emitter can move on to the next burst right away.
local Effects = require(script.Parent.Effects)

local Bursts = {}

local PARTICLES = "rbxasset://textures/particles/"
local GLOW = PARTICLES .. "explosion01_implosion_main.dds"
local RING = PARTICLES .. "explosion01_shockwave_main.dds"
local FIRE = PARTICLES .. "explosion01_core_main.dds"
local DARK = PARTICLES .. "explosion01_smoke_main.dds"
local SMOKE = PARTICLES .. "smoke_main.dds"
local STAR = PARTICLES .. "sparkles_main.dds"
local RUNE = PARTICLES .. "forcefield_vortex_main.dds"
local PUFF = "rbxasset://textures/explosion.png"
local SQUARE = PARTICLES .. "SquareParticle.png"

local C = Color3.fromRGB
local WHITE = C(255, 255, 255)
local PARALLEL = Enum.ParticleOrientation.VelocityParallel
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular

-- size and alpha are { time, value } points; size is multiplied by the scale of the burst.
local looks = {
	-- a soft ball of light
	glow = {
		texture = GLOW,
		count = 1,
		pool = 14,
		life = { 0.16, 0.2 },
		size = { { 0, 0.7 }, { 0.25, 1 }, { 1, 0.5 } },
		alpha = { { 0, 0 }, { 1, 1 } },
		emission = 1,
		brightness = 3,
	},
	-- shockwave lying on the ground; its scale is the radius it grows to
	ring = {
		texture = RING,
		count = 1,
		pool = 14,
		life = { 0.4, 0.4 },
		size = { { 0, 0.4 }, { 0.35, 2.4 }, { 1, 3.4 } },
		alpha = { { 0, 0 }, { 0.4, 0.2 }, { 1, 1 } },
		speed = { 0.02, 0.02 },
		emission = 1,
		brightness = 5,
		orientation = FLAT,
	},
	rune = {
		texture = RUNE,
		count = 1,
		pool = 8,
		life = { 0.9, 0.9 },
		size = { { 0, 1.2 }, { 0.15, 2.1 }, { 1, 2.3 } },
		alpha = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
		speed = { 0.02, 0.02 },
		emission = 1,
		brightness = 5,
		orientation = FLAT,
		spin = { 120, 160 },
	},
	fireball = {
		texture = FIRE,
		count = 5,
		pool = 12,
		life = { 0.3, 0.55 },
		size = { { 0, 0.5 }, { 0.3, 1.3 }, { 1, 1.7 } },
		alpha = { { 0, 0 }, { 0.5, 0.15 }, { 1, 1 } },
		speed = { 2, 6 },
		spread = 180,
		emission = 0.9,
		brightness = 3.5,
		turn = true,
		spin = { -80, 80 },
	},
	-- like fireball, but it takes any colour
	blast = {
		texture = PUFF,
		count = 5,
		pool = 12,
		life = { 0.25, 0.45 },
		size = { { 0, 0.4 }, { 0.3, 1 }, { 1, 1.4 } },
		alpha = { { 0, 0.1 }, { 0.4, 0.4 }, { 1, 1 } },
		speed = { 2, 6 },
		spread = 180,
		emission = 0.8,
		brightness = 2,
		turn = true,
		spin = { -90, 90 },
	},
	smoke = {
		texture = DARK,
		count = 4,
		pool = 12,
		life = { 0.8, 1.4 },
		size = { { 0, 0.7 }, { 1, 2.1 } },
		alpha = { { 0, 0.25 }, { 0.3, 0.35 }, { 1, 1 } },
		speed = { 1, 4 },
		spread = 60,
		rise = 5,
		influence = 0.4,
		turn = true,
		spin = { -30, 30 },
	},
	dust = {
		texture = SMOKE,
		count = 7,
		pool = 14,
		life = { 0.5, 1 },
		size = { { 0, 0.4 }, { 1, 1.6 } },
		alpha = { { 0, 0.45 }, { 1, 1 } },
		speed = { 5, 11 },
		spread = 85,
		drag = 5,
		influence = 1,
		turn = true,
		spin = { -40, 40 },
		color = C(120, 104, 90),
	},
	-- hot streaks under gravity
	sparks = {
		texture = GLOW,
		count = 10,
		pool = 14,
		life = { 0.25, 0.6 },
		size = { { 0, 0.34 }, { 1, 0.08 } },
		alpha = { { 0, 0 }, { 0.7, 0 }, { 1, 1 } },
		speed = { 14, 34 },
		spread = 75,
		rise = -60,
		drag = 1,
		emission = 1,
		brightness = 5,
		orientation = PARALLEL,
		stretch = 2.2,
	},
	-- glowing flakes that drift up
	embers = {
		texture = GLOW,
		count = 9,
		pool = 14,
		life = { 0.7, 1.7 },
		size = { { 0, 0.42 }, { 1, 0 } },
		alpha = { { 0, 0 }, { 1, 0.4 } },
		speed = { 1, 7 },
		spread = 180,
		rise = 9,
		drag = 2,
		emission = 1,
		brightness = 5,
	},
	shards = {
		texture = SQUARE,
		count = 8,
		pool = 12,
		life = { 0.4, 0.8 },
		size = { { 0, 0.5 }, { 0.8, 0.35 }, { 1, 0 } },
		alpha = { { 0, 0 }, { 1, 0 } },
		speed = { 10, 24 },
		spread = 85,
		rise = -55,
		emission = 0.7,
		brightness = 2,
		turn = true,
		spin = { -400, 400 },
	},
	splash = {
		texture = SMOKE,
		count = 9,
		pool = 10,
		life = { 0.35, 0.65 },
		size = { { 0, 0.5 }, { 1, 1.1 } },
		alpha = { { 0, 0.1 }, { 1, 1 } },
		speed = { 8, 20 },
		spread = 50,
		rise = -50,
		emission = 0.5,
		brightness = 1.6,
		turn = true,
		color = C(90, 215, 225),
	},
	stars = {
		texture = STAR,
		count = 5,
		pool = 8,
		life = { 0.3, 0.6 },
		size = { { 0, 0 }, { 0.2, 1 }, { 1, 0 } },
		alpha = { { 0, 0 }, { 1, 0 } },
		speed = { 3, 9 },
		spread = 180,
		drag = 3,
		emission = 1,
		brightness = 4,
		turn = true,
	},
	-- the next ones are thrown at something with Bursts.throw
	breath = {
		texture = FIRE,
		count = 9,
		pool = 16,
		life = { 0.3, 0.4 },
		size = { { 0, 0.5 }, { 0.5, 2.2 }, { 1, 3.6 } },
		alpha = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
		spread = 13,
		emission = 0.95,
		brightness = 4,
		turn = true,
		spin = { -160, 160 },
	},
	swarm = {
		texture = GLOW,
		count = 8,
		pool = 20,
		life = { 0.3, 0.4 },
		size = { { 0, 0.55 }, { 1, 0.5 } },
		alpha = { { 0, 0 }, { 0.9, 0 }, { 1, 1 } },
		spread = 11,
		emission = 0.9,
		brightness = 3,
		orientation = PARALLEL,
		stretch = 1,
	},
	-- the black half of the swarm: no emission, so it stays dark against the ground
	hornets = {
		texture = SQUARE,
		count = 7,
		pool = 20,
		life = { 0.3, 0.4 },
		size = { { 0, 0.4 }, { 1, 0.4 } },
		alpha = { { 0, 0 }, { 1, 0 } },
		spread = 13,
		influence = 1,
		orientation = PARALLEL,
		stretch = 0.8,
		color = C(16, 13, 12),
	},
	muzzle = {
		texture = FIRE,
		count = 7,
		pool = 8,
		life = { 0.12, 0.24 },
		size = { { 0, 0.8 }, { 1, 2.2 } },
		alpha = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } },
		spread = 16,
		emission = 1,
		brightness = 5,
		turn = true,
	},
}

local rings = {}
-- Particles per second that may be born; refilled over time.
local BUDGET = { low = 170, high = 900 }
local tokens, refilled = 300, 0

local function points(list, scale)
	local keys = {}
	for i, point in list do
		keys[i] = NumberSequenceKeypoint.new(point[1], point[2] * scale)
	end
	return NumberSequence.new(keys)
end

-- Sequences are cached per scale step, so a burst does not build new ones.
local function sized(look, scale)
	local key = math.max(1, math.floor(scale * 5 + 0.5))
	look.sizes = look.sizes or {}
	if not look.sizes[key] then
		look.sizes[key] = points(look.size, key / 5)
	end
	return look.sizes[key]
end

local function build(name)
	local look = looks[name]
	local list = { next = 1 }
	for i = 1, look.pool do
		local anchor = Instance.new("Attachment")
		anchor.Name = name
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.Rate = 0
		emitter.Texture = look.texture
		emitter.Lifetime = NumberRange.new(look.life[1], look.life[2])
		emitter.Speed = NumberRange.new(unpack(look.speed or { 0, 0 }))
		emitter.SpreadAngle = Vector2.new(look.spread or 0, look.spread or 0)
		emitter.Acceleration = Vector3.new(0, look.rise or 0, 0)
		emitter.Drag = look.drag or 0
		emitter.LightEmission = look.emission or 0
		emitter.LightInfluence = look.influence or 0
		emitter.Brightness = look.brightness or 1
		emitter.Transparency = points(look.alpha, 1)
		emitter.Color = ColorSequence.new(look.color or WHITE)
		emitter.Size = sized(look, 1)
		emitter.Orientation = look.orientation or Enum.ParticleOrientation.FacingCamera
		emitter.EmissionDirection = Enum.NormalId.Front
		if look.turn then
			emitter.Rotation = NumberRange.new(0, 360)
		end
		if look.spin then
			emitter.RotSpeed = NumberRange.new(look.spin[1], look.spin[2])
		end
		if look.stretch then
			emitter.Squash = NumberSequence.new(look.stretch)
		end
		emitter.Parent = anchor
		anchor.Parent = workspace.Terrain
		list[i] = { anchor = anchor, emitter = emitter, color = look.color or WHITE }
	end
	rings[name] = list
	return list
end

local function spend(wanted, important)
	local now = os.clock()
	local rate = BUDGET[if Effects.isSlow() then "low" else "high"]
	tokens = math.min(rate / 2, tokens + (now - refilled) * rate)
	refilled = now
	if important then
		tokens -= wanted
		return wanted
	end
	local granted = math.min(wanted, math.floor(tokens))
	tokens -= math.max(granted, 0)
	return granted
end

local UP = CFrame.lookAlong(Vector3.zero, Vector3.yAxis, Vector3.zAxis)

local function take(name, color, scale)
	local look = looks[name]
	local list = rings[name] or build(name)
	local item = list[list.next]
	list.next = list.next % #list + 1
	color = color or look.color or WHITE
	if item.color ~= color then
		item.color = color
		item.emitter.Color = ColorSequence.new(color)
	end
	if item.scale ~= scale then
		item.scale = scale
		item.emitter.Size = sized(look, scale)
		if look.speed then
			local fast = math.sqrt(scale)
			item.emitter.Speed = NumberRange.new(look.speed[1] * fast, look.speed[2] * fast)
		end
	end
	return item, look
end

local function fire(item, n)
	item.emitter.TimeScale = Effects.timeScale()
	item.emitter:Emit(n)
end

local function amount(look, count)
	local n = count or look.count
	return if n > 1 then Effects.count(n) else n
end

-- A burst at a position. `direction` is where the particles head for, up by default.
function Bursts.at(
	name: string,
	position: Vector3,
	color: Color3?,
	scale: number?,
	count: number?,
	direction: Vector3?
)
	local look = looks[name]
	local n = spend(amount(look, count), look.count == 1)
	if n <= 0 then
		return
	end
	local item = take(name, color, scale or 1)
	item.anchor.WorldCFrame = if direction and direction.Magnitude > 0.01
		then CFrame.lookAlong(position, direction)
		else UP + position
	fire(item, n)
end

-- Particles that cover the way from `from` to `to` in the given time.
function Bursts.throw(
	name: string,
	from: Vector3,
	to: Vector3,
	seconds: number,
	color: Color3?,
	scale: number?,
	count: number?
)
	local look = looks[name]
	local way = to - from
	if way.Magnitude < 0.1 then
		return
	end
	local n = spend(amount(look, count), false)
	if n <= 0 then
		return
	end
	local item = take(name, color, scale or 1)
	item.anchor.WorldCFrame = CFrame.lookAt(from, to)
	item.emitter.Lifetime = NumberRange.new(seconds * 0.85, seconds * 1.05)
	item.emitter.Speed = NumberRange.new(way.Magnitude / seconds * 0.8, way.Magnitude / seconds)
	fire(item, n)
end

local loops = {
	fire = {
		texture = FIRE,
		rate = 9,
		life = { 0.4, 0.7 },
		size = { { 0, 0.5 }, { 0.3, 0.8 }, { 1, 0.1 } },
		speed = { 3, 6 },
		brightness = 4,
	},
	glow = {
		texture = GLOW,
		rate = 12,
		life = { 0.5, 1 },
		size = { { 0, 0.3 }, { 1, 0 } },
		speed = { 3, 8 },
		brightness = 5,
	},
	haze = {
		texture = PUFF,
		rate = 7,
		life = { 0.5, 0.8 },
		size = { { 0, 0.8 }, { 1, 0.3 } },
		speed = { 2, 5 },
		brightness = 1.6,
	},
}

-- A steady emitter for something that burns, glows or rages. The caller switches Enabled and destroys the parent.
function Bursts.loop(
	kind: string,
	parent: Instance,
	color: Color3?,
	scale: number,
	rate: number?
): ParticleEmitter
	local look = loops[kind]
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = look.texture
	emitter.Rate = (rate or 1) * look.rate
	emitter.Lifetime = NumberRange.new(look.life[1], look.life[2])
	emitter.Size = points(look.size, scale)
	emitter.Speed = NumberRange.new(look.speed[1], look.speed[2])
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-90, 90)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Brightness = look.brightness
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.25, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(color or WHITE)
	emitter.Parent = parent
	return emitter
end

return Bursts
