-- What a final boss does, and how it is told beforehand:
--   circle, line and spots  red on the ground, with a filling that grows until the moment of the blow
--   ward                    a turning ring of runes and a screen that cracks when the hero hits it
--   phases                  a roar, a shockwave and a new colour
-- RunView and MonsterStatus hand in positions and monsters; everything here also works without a monster.
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local Fx = require(script.Parent.Fx)
local Numbers = require(script.Parent.Numbers)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)
local Signs = require(script.Parent.Signs)
local Sound = require(script.Parent.Sound)

local BossWarnings = {}

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local Neon, Smooth = Enum.Material.Neon, Enum.Material.SmoothPlastic
local RED, HOT = C(255, 36, 40), C(255, 120, 60)
local WARD, CRACK = C(165, 90, 255), C(215, 180, 255)
local STONE = C(82, 70, 66)
local HEIGHT = 0.5 -- of everything that lies on the road
local FILL = 0.6 -- transparency of the filling: the road and who stands on it stay visible
local PANELS = 6
local PHASES = { [2] = C(255, 90, 35), [3] = C(180, 60, 255) }

local generation = 0 -- a reset ends everything that is still running
local live = {} -- [part] = true, the parts of the warnings
local aims = {} -- [monsterId] = where the last warning pointed
local wards = {} -- [monster] = { panels, runes, radius, crackedAt }

local function keep(part)
	live[part] = true
	return part
end

local function give(parts)
	for _, part in parts do
		live[part] = nil
		Signs.drop(part)
	end
end

-- Calls draw(a) until the blow, then clears the parts away. draw may return false to end early.
local function show(seconds: number, parts, draw: (number) -> boolean?)
	local mine = generation
	Effects.animate(seconds, function(a)
		if mine ~= generation then
			return false
		end
		if draw(a) == false or a >= 1 then
			give(parts)
			return false
		end
		return true
	end)
end

local function grounded(position: Vector3, lift: number?): Vector3
	return V3(position.X, HEIGHT + (lift or 0), position.Z)
end

-- A red circle under a boss that is about to slam. getPosition returns nil when the boss is gone.
function BossWarnings.circle(getPosition: () -> Vector3?, radius: number, seconds: number)
	local edge = keep(Signs.ring(RED, 14))
	local fill = keep(Signs.part("Cylinder", RED, Smooth, FILL))
	local function draw(a)
		local at = getPosition()
		if not at then
			return false
		end
		Signs.lay(edge, grounded(at, 0.1), radius)
		Signs.disc(fill, grounded(at), math.max(radius * a, 0.5))
		return true
	end
	draw(0)
	show(seconds, { edge, fill }, draw)
end

-- A lane from the boss to its target, filling up from the boss outwards.
function BossWarnings.line(from: Vector3, to: Vector3, width: number, seconds: number, alive: (() -> any)?)
	local a0, a1 = grounded(from), grounded(to)
	local length = (a1 - a0).Magnitude
	if length < 0.5 then
		return
	end
	local frame = CFrame.lookAt(a0, a1)
	local parts = {}
	for i = 1, 4 do
		parts[i] =
			keep(Signs.part("Block", RED, if i == 4 then Smooth else Neon, if i == 4 then FILL else 0.15))
	end
	for i, side in { -1, 1 } do
		parts[i].Size = V3(0.3, 0.08, length)
		parts[i].CFrame = frame * CF(side * width / 2, 0.1, -length / 2)
	end
	parts[3].Size = V3(width, 0.08, 0.3)
	parts[3].CFrame = frame * CF(0, 0.1, -length)
	local function draw(a)
		local reach = math.max(length * a, 0.2)
		parts[4].Size = V3(width, 0.06, reach)
		parts[4].CFrame = frame * CF(0, 0, -reach / 2)
		return alive == nil or alive() ~= nil
	end
	draw(0)
	show(seconds, parts, draw)
end

-- Three to five circles that fill at the same pace.
function BossWarnings.spots(spots: { Vector3 }, radius: number, seconds: number, alive: (() -> any)?)
	local parts, fills = {}, {}
	for i, spot in spots do
		if i > 5 then
			break
		end
		local edge = keep(Signs.ring(RED, 20))
		local fill = keep(Signs.part("Cylinder", RED, Smooth, FILL))
		Signs.lay(edge, grounded(spot, 0.1), radius)
		Signs.disc(fill, grounded(spot), 0.5)
		table.insert(parts, edge)
		table.insert(parts, fill)
		table.insert(fills, { part = fill, at = grounded(spot) })
	end
	show(seconds, parts, function(a)
		for _, fill in fills do
			Signs.disc(fill.part, fill.at, math.max(radius * a, 0.5))
		end
		return alive == nil or alive() ~= nil
	end)
end

-- The windup event of a boss. Lines and spots are remembered for the strike that follows.
function BossWarnings.windup(event, origin: Vector3, getPosition: () -> Vector3?, seconds: number)
	local function place(x, z)
		return origin + V3(x, 0, z)
	end
	if event.shape == "line" then
		local aim = {
			shape = "line",
			from = place(event.x, event.z),
			to = place(event.toX, event.toZ),
			width = event.width,
		}
		aims[event.id] = aim
		BossWarnings.line(aim.from, aim.to, aim.width, seconds, getPosition)
	elseif event.shape == "spots" then
		local list = {}
		for i, spot in event.spots do
			list[i] = place(spot.x or spot[1], spot.z or spot[2])
		end
		aims[event.id] = { shape = "spots", spots = list, radius = event.radius }
		BossWarnings.spots(list, event.radius, seconds, getPosition)
	else
		BossWarnings.circle(getPosition, event.radius, seconds)
	end
end

local function burst(at: Vector3, radius: number)
	local ground = grounded(at)
	Bursts.at("ring", ground, RED, radius)
	Bursts.at("dust", ground, nil, radius * 0.3, 9)
	Bursts.at("shards", ground + V3(0, 0.5, 0), STONE, 1.4, 9)
	Fx.debris(ground, STONE, 3, 0.8, 18, 0.7)
	Fx.scar(ground, radius * 0.6, C(8, 7, 9), 3)
end

-- The blow of a line or of spots lands.
function BossWarnings.strike(id: number)
	local aim = aims[id]
	aims[id] = nil
	if not aim then
		return
	end
	if aim.shape == "line" then
		local way = aim.to - aim.from
		local steps = math.clamp(math.floor(way.Magnitude / (aim.width * 1.2)), 2, 5)
		for i = 1, steps do
			Effects.after((i - 1) * 0.05, function()
				burst(aim.from + way * (i / steps), aim.width * 0.7)
			end)
		end
	else
		for _, spot in aim.spots do
			burst(spot, aim.radius)
		end
	end
end

---------------------------------------------------------------------------
-- the ward
---------------------------------------------------------------------------

local function layWard(ward, monster, position: Vector3, clock: number)
	local height, radius = monster.height * 0.8, ward.radius
	local middle = position + V3(0, height / 2, 0)
	for i, panel in ward.panels do
		local turn = ANG(0, clock * 0.4 + i / PANELS * math.pi * 2, 0)
		panel.CFrame = CF(middle) * turn * CF(0, 0, -radius)
	end
	for i, rune in ward.runes do
		local turn = ANG(0, -clock * 1.3 + i / PANELS * math.pi * 2, 0)
		rune.CFrame = CF(position.X, HEIGHT + 0.6, position.Z)
			* turn
			* CF(0, 0, -radius * 1.2)
			* ANG(0, 0, 0.8)
	end
end

local function dropWard(monster)
	local ward = wards[monster]
	if not ward then
		return nil
	end
	wards[monster] = nil
	give(ward.panels)
	give(ward.runes)
	return ward
end

-- Raises or removes the ward around a boss. Safe to call twice.
function BossWarnings.ward(monster, on: boolean)
	if not on then
		dropWard(monster)
		return
	end
	if wards[monster] then
		return
	end
	local radius = monster.height * 0.38 + 2
	local width = 2 * radius * math.tan(math.pi / PANELS)
	local ward = { panels = {}, runes = {}, radius = radius, crackedAt = 0 }
	for i = 1, PANELS do
		local panel = keep(Signs.part("Block", WARD, Smooth, 0.82))
		panel.Size = V3(width, monster.height * 0.8, 0.2)
		ward.panels[i] = panel
		local rune = keep(Signs.part("Block", CRACK, Neon, 0.1))
		rune.Size = V3(1.1, 0.12, 1.1)
		ward.runes[i] = rune
	end
	wards[monster] = ward
	layWard(ward, monster, monster.model:GetPivot().Position, Effects.clock())
end

function BossWarnings.warded(monster): boolean
	return wards[monster] ~= nil
end

function BossWarnings.follow(monster, position: Vector3, clock: number)
	local ward = wards[monster]
	if ward then
		layWard(ward, monster, position, clock)
	end
end

-- The hero hits the screen from `from`: it cracks on that side.
function BossWarnings.wardHit(monster, from: Vector3)
	local ward = wards[monster]
	local now = os.clock()
	if not ward or now - ward.crackedAt < 0.2 then
		return
	end
	ward.crackedAt = now
	local foot = monster.model:GetPivot().Position
	local way = (from - foot) * V3(1, 0, 1)
	if way.Magnitude < 0.1 then
		return
	end
	local out = way.Unit
	local side = V3(-out.Z, 0, out.X)
	local centre = foot + out * ward.radius * 1.05 + V3(0, math.min(monster.height * 0.35, 4), 0)
	local start = math.random() * 6
	for i = 1, 3 do
		local angle = start + i * 2.1
		local bend = centre + side * math.cos(angle) * 1.2 + V3(0, math.sin(angle) * 1.2, 0)
		local tip = bend + side * math.cos(angle + 0.6) * 1.4 + V3(0, math.sin(angle + 0.6) * 1.4, 0)
		Fx.beam(centre, bend, 0.18, CRACK, 0.5)
		Fx.beam(bend, tip, 0.1, CRACK, 0.5)
	end
	Bursts.at("shards", centre, CRACK, 0.9, 6)
	Sound.play("shield")
end

-- The screen bursts: its pieces fly and the world holds its breath.
function BossWarnings.wardBreak(monster)
	local ward = dropWard(monster)
	local foot = monster.model:GetPivot().Position
	local middle = foot + V3(0, monster.height * 0.45, 0)
	if ward then
		local height = monster.height * 0.8
		for i = 1, PANELS do
			local out = Fx.flat(i / PANELS * math.pi * 2)
			local start = middle + out * ward.radius
			local spin = Fx.rand(-6, 6)
			Effects.emit(0, 0.9, "Wedge", WARD, Smooth, function(p, a)
				local t = a * 0.9
				p.Size = V3(0.2, height * 0.35, ward.radius * 0.6) * math.max(1 - a, 0.05)
				p.CFrame = CF(start + out * t * 16 + V3(0, t * 10 - t * t * 20, 0))
					* ANG(spin * t, spin * t * 0.5, 0)
				p.Transparency = 0.35 + 0.65 * a
			end)
		end
	end
	Bursts.at("shards", middle, CRACK, 2.4, 24)
	Bursts.at("ring", grounded(foot), WARD, monster.height)
	Effects.slowMotion(0.5, 0.35)
	ScreenFlash.show(WARD, 0.5, 0.3)
	Shake.add(1, 0.7)
	Numbers.word(middle + V3(0, monster.height * 0.5, 0), "WARD BROKEN", CRACK)
	Sound.play("ward_break")
end

-- The ward held: a wave over everything around the boss.
function BossWarnings.wardFail(position: Vector3)
	local ground = grounded(position)
	for i, radius in { 14, 30, 45 } do
		Effects.after((i - 1) * 0.1, function()
			Bursts.at("ring", ground, if i == 2 then RED else WARD, radius)
		end)
	end
	Bursts.at("dust", ground, nil, 3, 14)
	ScreenFlash.show(WARD, 0.5, 0.3)
	Shake.add(1.2, 0.8)
	Sound.play("slam")
end

-- A new phase. `monster` keeps its new colour around it until it falls.
function BossWarnings.phase(monster, phase: number)
	local color = PHASES[phase] or PHASES[3]
	local foot = monster.model:GetPivot().Position
	local ground = grounded(foot)
	Bursts.at("ring", ground, color, monster.height)
	Effects.after(0.18, function()
		Bursts.at("ring", ground, color, monster.height * 1.7)
	end)
	Bursts.at("blast", foot + V3(0, monster.height * 0.6, 0), color, monster.height * 0.22, 5)
	Bursts.at("embers", foot + V3(0, monster.height * 0.4, 0), color, 2, 20)
	local root = monster.model.PrimaryPart
	if root then
		if not monster.phaseHaze then
			local at = Instance.new("Attachment")
			at.Position = V3(0, monster.height * 0.35, 0)
			at.Parent = root
			monster.phaseHaze = Bursts.loop("haze", at, color, monster.height * 0.22, 1.2)
		end
		monster.phaseHaze.Color = ColorSequence.new(color)
	end
	ScreenFlash.show(color, 0.45, 0.35)
	Shake.add(0.8, 0.8)
	Sound.play("enrage")
end

-- The shield wall of a tank: a plate of light that it carries in front of it.
function BossWarnings.raiseWall(monster)
	if monster.wall then
		return
	end
	local size = math.sqrt(monster.def.size)
	local plate = keep(Signs.part("Block", C(110, 195, 255), Smooth, 0.55))
	plate.Size = V3(2.5 * size, 2.6 * size, 0.18)
	local rim = keep(Signs.part("Block", C(190, 230, 255), Neon, 0.25))
	rim.Size = V3(2.6 * size, 0.18, 0.24)
	monster.wall = { plate = plate, rim = rim, size = size }
end

function BossWarnings.followWall(monster, position: Vector3)
	local wall = monster.wall
	if not wall then
		return
	end
	local look = monster.look
	if not look or look.Magnitude < 0.05 then
		look = V3(0, 0, -1)
	end
	local size = wall.size
	local frame = CFrame.lookAlong(position + look.Unit * 1.7 * size + V3(0, 1.6 * size, 0), look)
	wall.plate.CFrame = frame
	wall.rim.CFrame = frame * CF(0, 1.3 * size, 0)
end

function BossWarnings.dropWall(monster)
	local wall = monster.wall
	if wall then
		monster.wall = nil
		give({ wall.plate, wall.rim })
	end
end

-- The wall flies to pieces.
function BossWarnings.breakWall(monster, mine: boolean?)
	local wall = monster.wall
	if not wall then
		return
	end
	local at = wall.plate.Position
	BossWarnings.dropWall(monster)
	Bursts.at("shards", at, C(140, 210, 255), 1.4 * wall.size, 14)
	Bursts.at("ring", grounded(at), C(110, 195, 255), 3 * wall.size)
	Sound.play("shield")
	if mine then
		Numbers.word(at + V3(0, 3, 0), "WALL BROKEN", HOT)
	end
end

-- Everything off a monster that is removed.
function BossWarnings.clear(monster)
	dropWard(monster)
	BossWarnings.dropWall(monster)
end

function BossWarnings.reset()
	generation += 1
	for part in live do
		Signs.drop(part)
	end
	table.clear(live)
	for monster in wards do
		wards[monster] = nil
	end
	table.clear(aims)
end

return BossWarnings
