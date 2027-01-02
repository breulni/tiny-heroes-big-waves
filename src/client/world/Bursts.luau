-- Pooled particle bursts. Every look has a handful of emitters that take turns, so firing one creates nothing.
-- Particles stay where they were born, so an emitter can move on to the next burst right away.
local Effects = require(script.Parent.Effects)
local BurstLooks = require(script.Parent.BurstLooks)

local Bursts = {}

local WHITE = Color3.new(1, 1, 1)
local looks = BurstLooks.once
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

-- Bright bursts on one spot add up to a white hole that hides the monsters, so there only a few may overlap.
local BRIGHT = { glow = true, fireball = true, blast = true, breath = true }
local CROWD_REACH, CROWD_TIME, CROWD_MOST = 6, 0.22, 3
local recent, nextRecent = {}, 1
for i = 1, 12 do
	recent[i] = { at = -1, position = Vector3.zero }
end

local function crowded(name, position)
	if not BRIGHT[name] then
		return false
	end
	local now, near = os.clock(), 0
	for _, spot in recent do
		if now - spot.at < CROWD_TIME and (spot.position - position).Magnitude < CROWD_REACH then
			near += 1
		end
	end
	if near >= CROWD_MOST then
		return true
	end
	local spot = recent[nextRecent]
	spot.at, spot.position = now, position
	nextRecent = nextRecent % #recent + 1
	return false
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
		-- drawn a little toward the camera, or the ground cuts fire and smoke off in a straight line
		item.emitter.ZOffset = (look.front or 0) * scale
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

-- Fire and smoke on top of your own hero stay small: you have to see yourself and what hits you.
local THICK = { glow = true, fireball = true, blast = true, smoke = true }
local player = game:GetService("Players").LocalPlayer
local function kept(name, position, scale)
	local character = THICK[name] and scale > 1.4 and player.Character
	local root = character and character.PrimaryPart
	if root and (root.Position - position).Magnitude < 9 + scale then
		return math.max(1.4, scale * 0.55)
	end
	return scale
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
	-- big ones (specials, bosses) always show
	if (scale or 1) < 6 and crowded(name, position) then
		return
	end
	local look = looks[name]
	local n = spend(amount(look, count), look.count == 1)
	if n <= 0 then
		return
	end
	local item = take(name, color, kept(name, position, scale or 1))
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
	if way.Magnitude < 0.1 or crowded(name, to) then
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

-- A steady emitter for something that burns, glows or rages. The caller switches Enabled and destroys the parent.
function Bursts.loop(
	kind: string,
	parent: Instance,
	color: Color3?,
	scale: number,
	rate: number?
): ParticleEmitter
	local look = BurstLooks.loops[kind]
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = look.texture
	emitter.Rate = (rate or 1) * look.rate
	emitter.Lifetime = NumberRange.new(look.life[1], look.life[2])
	emitter.Size = points(look.size, scale)
	emitter.Speed = NumberRange.new(look.speed[1], look.speed[2])
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-90, 90)
	emitter.LightEmission = 0.5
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
