-- The show around a hero: light behind a swing, after images, and being placed, upgraded, evolved, possessed,
-- stunned or overdriven. What the hero itself does is in HeroMoves.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local HeroMoments = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local after = Effects.after
local LIFT = V3(0, 0.5, 0)
local GOLD, FIRE, CRYSTAL = C(255, 196, 84), C(255, 120, 35), C(80, 200, 255)
local STONE = C(74, 66, 66)
local IRON, CURSE = C(52, 50, 62), C(170, 90, 255)
local WHITE = Color3.new(1, 1, 1)

---------------------------------------------------------------------------
-- light behind a swing
---------------------------------------------------------------------------

-- A crescent is one curved beam between two attachments: from a 60 frames per second swing a normal trail would
-- only make four straight lines.
local ARCS = { low = 5, high = 14 }
local LINGER = 0.17 -- seconds in which the tail catches up
local WIDEST = 2.9 -- radians that one curve can cover
local arcs = {}
local busyArcs = 0

local function newBeam(tail, head, layer, alpha)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = tail, head
	beam.FaceCamera = true
	beam.Segments = 16
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Brightness = 2.5
	beam.ZOffset = layer
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.55, 1 - (1 - alpha) * 0.5),
		NumberSequenceKeypoint.new(1, alpha),
	})
	beam.Enabled = false
	beam.Parent = head
	return beam
end

local function takeArc()
	if busyArcs >= ARCS[if Effects.isSlow() then "low" else "high"] then
		return nil
	end
	busyArcs += 1
	local arc = table.remove(arcs)
	if arc then
		return arc
	end
	local tail, head = Instance.new("Attachment"), Instance.new("Attachment")
	tail.Name, head.Name = "ArcTail", "ArcHead"
	tail.Parent, head.Parent = workspace.Terrain, workspace.Terrain
	return {
		tail = tail,
		head = head,
		glow = newBeam(tail, head, 0, 0.35),
		core = newBeam(tail, head, 0.2, 0),
		color = nil,
	}
end

local function giveArc(arc)
	arc.glow.Enabled, arc.core.Enabled = false, false
	busyArcs -= 1
	table.insert(arcs, arc)
end

local function bend(arc, plane, radius, from, to, side)
	local curve = 4 / 3 * math.tan(math.abs(to - from) / 4) * radius
	arc.glow.CurveSize0, arc.glow.CurveSize1 = curve, curve
	arc.core.CurveSize0, arc.core.CurveSize1 = curve, curve
	-- angle 0 is straight ahead, positive to the right; the red axis of an attachment is where the curve heads for
	local sin0, cos0, sin1, cos1 = math.sin(from), math.cos(from), math.sin(to), math.cos(to)
	arc.tail.WorldCFrame = plane
		* CFrame.fromMatrix(V3(sin0, 0, -cos0) * radius, V3(cos0, 0, sin0) * side, V3(0, side, 0))
	arc.head.WorldCFrame = plane
		* CFrame.fromMatrix(V3(sin1, 0, -cos1) * radius, V3(cos1, 0, sin1) * side, V3(0, side, 0))
end

-- Draws an arc of HeroMoves around the hero, wherever it moves meanwhile.
function HeroMoments.arc(view, spec, color: Color3, pace: number)
	local arc = takeArc()
	if not arc then
		return
	end
	if arc.color ~= color then
		arc.color = color
		arc.glow.Color = ColorSequence.new(color)
		arc.core.Color = ColorSequence.new(color:Lerp(WHITE, 0.35), color:Lerp(WHITE, 0.85))
	end
	local height, mirror = view.height, view.side
	local radius = height * (spec.size or 0.8)
	local thick = height * (if view.level >= 3 then 0.24 else 0.18)
	arc.glow.Width0, arc.core.Width0 = 0, 0
	local tilt = if spec.front then ANG(math.pi / 2, 0, 0) else ANG(0, 0, spec.roll * mirror)
	local from, to = spec.from * mirror, spec.to * mirror
	local side = if to > from then 1 else -1
	local middle = height * (spec.y or 0.45)
	local seconds = math.max(spec.time * pace, 0.045)
	local total = seconds + LINGER
	Effects.animate(total, function(a)
		if a >= 1 or not view.model.Parent then
			giveArc(arc)
			return false
		end
		local t = a * total
		local ahead = 1 - (1 - math.min(t / seconds, 1)) ^ 2
		local behind = math.clamp((t - seconds * 0.6) / (total - seconds * 0.6), 0, 1) ^ 1.5
		local head = from + (to - from) * ahead
		local tail = from + (head - from) * behind
		if math.abs(head - tail) > WIDEST then
			tail = head - WIDEST * side
		end
		local shown = math.abs(head - tail) > 0.05
		arc.glow.Enabled, arc.core.Enabled = shown, shown
		if shown then
			-- thins out while the tail catches up
			local width = thick * (1 - behind * 0.85)
			arc.glow.Width1, arc.core.Width1 = width, width * 0.4
			bend(
				arc,
				view.shown * CF(view.root.X, view.root.Y + middle, view.root.Z) * tilt,
				radius,
				tail,
				head,
				side
			)
		end
		return true
	end)
end

---------------------------------------------------------------------------
-- after images, white hot armour, runes
---------------------------------------------------------------------------

local GHOSTS = 3 -- per hero
local GHOST_TIME = 0.26
local ghostsOut = 0

local function newGhost(view, color)
	local parts = {}
	for i, mesh in view.meshes do
		local part = mesh:Clone()
		part:ClearAllChildren()
		part.TextureID = ""
		part.Material = Enum.Material.Neon
		part.Color = color
		part.CastShadow = false
		part.Transparency = 1
		part.Parent = Effects.folder()
		parts[i] = part
	end
	return { parts = parts, free = true }
end

-- Leaves a fading copy of the hero where it is now. The copies are made once per hero and used again.
function HeroMoments.ghost(view, color: Color3)
	if Effects.isSlow() or ghostsOut >= 8 then
		return
	end
	view.ghosts = view.ghosts or {}
	local ghost
	for _, one in view.ghosts do
		if one.free then
			ghost = one
			break
		end
	end
	if not ghost then
		if #view.ghosts >= GHOSTS then
			return
		end
		ghost = newGhost(view, color)
		table.insert(view.ghosts, ghost)
	end
	ghost.free = false
	ghostsOut += 1
	for i, part in ghost.parts do
		part.CFrame = view.meshes[i].CFrame
		part.Size = view.meshes[i].Size
	end
	Effects.animate(GHOST_TIME, function(a)
		for _, part in ghost.parts do
			part.Transparency = 0.7 + 0.3 * a
		end
		if a >= 1 then
			ghost.free = true
			ghostsOut -= 1
		end
		return true
	end)
end

function HeroMoments.forget(view)
	for _, ghost in view.ghosts or {} do
		for _, part in ghost.parts do
			part:Destroy()
		end
	end
	view.ghosts = nil
end

-- Without its texture a mesh shows its own colour: for a moment the armour is white hot.
function HeroMoments.flash(view, color: Color3, delay: number, seconds: number)
	local meshes = view.meshes
	local function set(on)
		for _, mesh in meshes do
			local texture = mesh:GetAttribute("Texture") or mesh.TextureID
			mesh:SetAttribute("Texture", texture)
			mesh.TextureID = if on then "" else texture
			mesh.Material = if on then Enum.Material.Neon else Enum.Material.Plastic
			mesh.Color = color:Lerp(WHITE, 0.6)
		end
	end
	after(delay, function()
		set(true)
		after(seconds, function()
			set(false)
		end)
	end)
end

-- Sparks that circle the caster while the spell builds up.
function HeroMoments.orbit(view, color: Color3, seconds: number)
	for i = 1, Effects.count(3) do
		local ready = false
		Effects.emit(0, seconds, "Streak", color:Lerp(WHITE, 0.6), Enum.Material.Neon, function(p, a)
			if not ready then
				ready = true
				p.Size = V3(0.35, 0.35, 0.35)
				p.Top.Position, p.Bottom.Position = V3(0, 0.3, 0), V3(0, -0.3, 0)
				p.Trail.Color = ColorSequence.new(color)
				p.Trail.Lifetime = 0.2
			end
			local angle = i * 2.1 + a * seconds * 15
			local reach = view.height * 0.45 * math.min(a * 5, 1) * math.min((1 - a) * 5, 1)
			local up = view.height * (0.25 + 0.2 * i) + view.root.Y
			p.CFrame = CF(view.shown.Position + Fx.flat(angle) * reach + V3(0, up, 0))
		end)
	end
end

-- Feet on the ground again after a jump.
function HeroMoments.touch(position: Vector3, big: boolean)
	Bursts.at("dust", position, nil, if big then 1.5 else 1, if big then 8 else 5)
	if big then
		Fx.debris(position, STONE, 3, 0.5, 12, 0.5)
	end
end

function HeroMoments.skid(position: Vector3)
	Bursts.at("dust", position, nil, 0.9, 3)
	Bursts.at("sparks", position + LIFT, C(255, 214, 130), 0.5, 3)
end

---------------------------------------------------------------------------
-- placed, upgraded, evolved
---------------------------------------------------------------------------

-- What every hero is made of: the burst that trails behind the fall and jumps out of the landing.
local ELEMENTS = {
	BakerBram = { "fireball", nil },
	FisherFinn = { "splash", C(60, 220, 230) },
	BeeKeeperBea = { "swarm", C(255, 190, 50) },
	BlacksmithBerta = { "sparks", C(255, 190, 90) },
	GardenerGwen = { "shards", C(120, 230, 80) },
	PiratePip = { "blast", C(90, 240, 170) },
	WizardWisp = { "stars", C(150, 210, 255) },
	DragonPupDodo = { "fireball", nil },
}

local function element(view, position, scale, count)
	local kind = ELEMENTS[view.heroId]
	Bursts.at(kind[1], position, kind[2], scale, count)
end

-- The burning tail of a hero that falls out of the sky.
function HeroMoments.meteor(view, color: Color3, seconds: number)
	local height = view.height
	local ready = false
	Bursts.at("rune", view.cframe.Position + LIFT, color, height * 0.5)
	Effects.emit(0, seconds + 0.05, "Streak", color:Lerp(WHITE, 0.5), Enum.Material.Neon, function(p, a)
		if not ready then
			ready = true
			p.Size = V3(1, 1, 1) * height * 0.3
			p.Top.Position, p.Bottom.Position = V3(0, height * 0.42, 0), V3(0, -height * 0.42, 0)
			p.Trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.4), color)
			p.Trail.Lifetime = 0.22
		end
		p.CFrame = view.shown * CF(view.root + V3(0, height * 0.35, 0))
		p.Transparency = if a > 0.9 then 1 else 0
	end)
	local puffs = 0
	Effects.animate(seconds, function(a)
		if a * 6 > puffs then
			puffs += 1
			element(view, view.shown * (view.root + V3(0, height * 0.6, 0)), height * 0.14, 3)
		end
		return true
	end)
end

-- Lands from the sky; `land` is when the model touches the ground.
function HeroMoments.place(view, color: Color3, land: number)
	local position = view.cframe.Position
	after(land, function()
		Bursts.at("ring", position + LIFT, color, 9)
		Bursts.at("dust", position, nil, 1.9, 11)
		Bursts.at("glow", position + V3(0, 1.5, 0), color, 8)
		element(view, position + V3(0, 1, 0), 1.6, 8)
		Fx.debris(position, STONE, 6, 0.8, 18, 0.6)
		Fx.cracks(position, 6, color, 1.1, 0, 5)
		Shake.add(0.16)
	end)
end

function HeroMoments.levelUp(view, color: Color3, land: number)
	local position, height = view.cframe.Position, view.height
	Bursts.at("rune", position + LIFT, GOLD, 6)
	Fx.pillar(position, GOLD, height * 2.4, 2.8, land * 1.1)
	Bursts.at("embers", position + V3(0, height * 0.4, 0), color, 1.2, 14)
	-- the new armour comes out of the light at the highest point
	HeroMoments.flash(view, GOLD, land * 0.6, 0.1)
	after(land * 0.6, function()
		local top = position + V3(0, height, 0)
		Bursts.at("glow", top, GOLD, height * 1.7)
		element(view, top, 1.5, 9)
		Bursts.at("sparks", top, GOLD, 1.2, 12)
	end)
	after(land, function()
		Bursts.at("ring", position + LIFT, color, 9)
		Bursts.at("ring", position + LIFT, GOLD, 5.5)
		Bursts.at("dust", position, nil, 1.6, 9)
		Fx.debris(position, STONE, 4, 0.7, 16, 0.5)
		Shake.add(0.2)
	end)
end

-- The Champion: `land` is the moment the giant comes down.
function HeroMoments.evolve(view, color: Color3, land: number)
	local position, height = view.cframe.Position, view.height
	Bursts.at("rune", position + LIFT, color, 9)
	Fx.pillar(position, GOLD, height * 4, height * 0.7, land * 1.25)
	Fx.pillar(position, WHITE, height * 4, height * 0.3, land)
	Shake.add(0.35, land)
	for i = 1, Effects.count(6) do
		after(i * land / 7, function()
			local start = position + Fx.flat(i * 1.3) * height * 0.9
			Bursts.at("embers", start + V3(0, i * 0.9, 0), if i % 2 == 0 then GOLD else color, 1.5, 9)
			element(view, position + Fx.flat(i * 1.3 + 3) * height * 0.8 + V3(0, i, 0), 1.3, 4)
		end)
	end
	HeroMoments.orbit(view, color, land * 0.95)
	HeroMoments.flash(view, color, land * 0.82, 0.12)
	Fx.light(position + V3(0, height, 0), color, 40, 5, land * 1.4)
	after(land * 0.82, function()
		Bursts.at("glow", position + V3(0, height * 1.5, 0), WHITE, height * 2)
		Bursts.at("stars", position + V3(0, height * 1.5, 0), GOLD, 3, 8)
	end)
	after(land, function()
		element(view, position + V3(0, 2, 0), 3, 14)
		ScreenFlash.show(color, 0.8, 0.35)
		Shake.add(0.95)
		Bursts.at("ring", position + LIFT, GOLD, 17)
		Bursts.at("blast", position + V3(0, 2, 0), color, 6, 7)
		Bursts.at("dust", position, nil, 2.6, 14)
		Bursts.at("sparks", position + V3(0, 2, 0), GOLD, 2.2, 26)
		Bursts.at("embers", position + V3(0, height * 0.5, 0), color, 2, 24)
		Fx.debris(position, STONE, 9, 1.1, 24, 0.8)
		Fx.cracks(position, 11, color, 2, 0, 8)
		Fx.scar(position, 7, C(8, 7, 9), 5)
	end)
	after(land + 0.12, function()
		Bursts.at("ring", position + LIFT, color, 11)
	end)
end

-- A player steps into the hero.
function HeroMoments.possess(position: Vector3, height: number, mine: boolean)
	Fx.pillar(position, CRYSTAL, height * 3.4, 3.4, 0.6)
	Bursts.at("rune", position + LIFT, CRYSTAL, 8)
	Bursts.at("ring", position + LIFT, CRYSTAL, 12)
	Bursts.at("blast", position + V3(0, height * 0.4, 0), CRYSTAL, 3.4)
	Bursts.at("stars", position + V3(0, height * 0.6, 0), C(210, 245, 255), 2.2, 9)
	Bursts.at("embers", position + V3(0, 2, 0), CRYSTAL, 1.6, 20)
	Fx.light(position + V3(0, 4, 0), CRYSTAL, 34, 6, 0.6)
	if mine then
		ScreenFlash.show(CRYSTAL, 0.75, 0.35)
		Shake.add(0.5)
	end
end

function HeroMoments.release(position: Vector3)
	Bursts.at("ring", position + LIFT, CRYSTAL, 6)
	Bursts.at("embers", position + V3(0, 3, 0), CRYSTAL, 1.2, 12)
end

-- Foot dust of a hero that runs around.
function HeroMoments.step(position: Vector3)
	Bursts.at("dust", position, nil, 0.9, 3)
end

-- Two bands of iron chain with a violet glow, for as long as the hero is stunned.
function HeroMoments.chains(getFrame: () -> CFrame?, height: number, seconds: number)
	local bands = if Effects.isSlow() then 1 else 2
	local links = if Effects.isSlow() then 4 else 6
	local radius = height * 0.33
	local function link(band, tilt, i)
		local bright = i % 3 == 0
		local material = if bright then Enum.Material.Neon else Enum.Material.Metal
		Effects.emit(0.05, seconds, "Block", if bright then CURSE else IRON, material, function(p, a)
			local frame = getFrame()
			if not frame then
				p.Transparency = 1
				return
			end
			local t = a * seconds
			local tighten = 1 + 0.8 * math.max(0, 1 - t * 6)
			local open = math.max(0, (t - seconds + 0.15) / 0.15)
			p.Transparency = open
			p.Size = V3(radius * 1.25, 0.42, 0.3)
			p.CFrame = CF(frame.Position + V3(0, height * (0.24 + band * 0.18), 0))
				* tilt
				* ANG(0, i / links * math.pi * 2 + t * 0.5, 0)
				* CF(0, 0, radius * (tighten + open))
		end)
	end
	for band = 1, bands do
		local tilt = ANG(0.35 * (if band == 1 then 1 else -1), 0, 0.3)
		for i = 1, links do
			link(band, tilt, i)
		end
	end
	local start = getFrame()
	if start then
		Bursts.at("sparks", start.Position + V3(0, height * 0.5, 0), CURSE, 1, 8)
	end
	after(seconds, function()
		local frame = getFrame()
		if frame then
			Bursts.at("shards", frame.Position + V3(0, height * 0.5, 0), C(120, 112, 134), 0.7, 7)
		end
	end)
end

-- The war cry reaches one hero.
function HeroMoments.overdrive(position: Vector3, height: number)
	Bursts.at("ring", position + LIFT, FIRE, 6)
	Bursts.at("fireball", position + V3(0, height * 0.4, 0), nil, 2.6, 4, V3(0, 1, 0))
	Bursts.at("embers", position + V3(0, 2, 0), FIRE, 1.3, 10)
end

return HeroMoments
