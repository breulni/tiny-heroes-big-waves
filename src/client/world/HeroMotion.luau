-- How heroes move: plays the moves of HeroMoves on top of breathing, running and the mood of the run.
-- A pose is a list of plain numbers, one per channel, so blending is cheap and a frame creates no tables.
-- Models face -Z; positive X rotation leans the body back and lifts the weapon.
local Effects = require(script.Parent.Effects)
local HeroMoves = require(script.Parent.HeroMoves)

local HeroMotion = {}

local CF, ANG, YXZ = CFrame.new, CFrame.Angles, CFrame.fromEulerAnglesYXZ
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local TURN = pi * 2

local CHANNELS = {
	"x",
	"y",
	"z",
	"pitch",
	"yaw",
	"roll",
	"flip",
	"arm",
	"armYaw",
	"armRoll",
	"armY",
	"armZ",
	"wings",
	"tall",
	"grow",
}
local N = #CHANNELS
local INDEX = {}
for i, name in CHANNELS do
	INDEX[name] = i
end
local X, Y, Z, PITCH, YAW, ROLL, FLIP = 1, 2, 3, 4, 5, 6, 7
local ARM, ARM_YAW, ARM_ROLL, ARM_Y, ARM_Z = 8, 9, 10, 11, 12
local WINGS, TALL, GROW = 13, 14, 15
local ANGLE =
	{ [YAW] = true, [ROLL] = true, [FLIP] = true, [ARM] = true, [ARM_YAW] = true, [ARM_ROLL] = true }

local BUILT_FOR = 9 -- studs; the offsets in HeroMoves are for a hero this high
local SHORTEST = 0.16 -- seconds of the fastest move
local BLEND = 0.08 -- seconds to get out of the previous move
local TWICE = 0.04 -- attacks closer together than this are one move
local COMBO_BREAK = 5 -- seconds without an attack after which a combo starts over
local STRIKE_BREAK = 3.4
local TOO_FAST = 0.7 -- share of its time that a finisher needs to stay readable
local FORM_SWING = { 0.94, 1, 1.08, 1.12 } -- higher forms swing wider
local READY = 4 -- seconds a hero stays on edge after an attack

---------------------------------------------------------------------------
-- playing keys
---------------------------------------------------------------------------

local eases = {
	line = function(k)
		return k
	end,
	-- quick start, settles: winding up
	out = function(k)
		return 1 - (1 - k) ^ 3
	end,
	-- accelerates into the end: a blow, or landing
	snap = function(k)
		return k * k * k
	end,
	smooth = function(k)
		return k * k * (3 - 2 * k)
	end,
	-- shoots past the end and comes back
	back = function(k)
		local b = k - 1
		return 1 + b * b * (2.7 * b + 1.7)
	end,
}

-- One track per channel that the move uses. extra = turn of the arm that makes this weapon point the same way as
-- one that is held upright, see HeroMotion.grip.
local function compile(move, extraTurn)
	local tracks = {}
	for index, name in CHANNELS do
		local times, values, curves = { 0 }, { 0 }, { eases.line }
		local extra = if name == "arm" then extraTurn else 0
		for _, key in move.keys do
			local value = key.pose[name]
			if value then
				if key.at == 0 then
					values[1] = value + extra
				else
					table.insert(times, key.at)
					table.insert(values, value + extra)
					table.insert(curves, eases[key.ease])
				end
			end
		end
		if #times > 1 or values[1] ~= 0 then
			if times[#times] < move.time then
				local last = values[#values]
				table.insert(times, move.time)
				-- after a full turn it is already facing the right way
				table.insert(values, if ANGLE[index] then math.round(last / TURN - 0.06) * TURN else 0)
				table.insert(curves, eases.smooth)
			end
			table.insert(tracks, { channel = index, times = times, values = values, curves = curves })
		end
	end
	return tracks
end

local compiled = {}
local function tracksOf(move, extraTurn)
	local list = compiled[extraTurn]
	if not list then
		list = {}
		compiled[extraTurn] = list
	end
	if not list[move] then
		list[move] = compile(move, extraTurn)
	end
	return list[move]
end

local function add(tracks, t, out, swing)
	for _, track in tracks do
		local times, values = track.times, track.values
		local last = #times
		local i = 2
		while i < last and times[i] < t do
			i += 1
		end
		local from = times[i - 1]
		local value = values[i]
		if t < times[i] then
			value = values[i - 1] + (value - values[i - 1]) * track.curves[i]((t - from) / (times[i] - from))
		end
		local channel = track.channel
		out[channel] += if channel <= Z then value * swing else value
	end
end

---------------------------------------------------------------------------
-- choosing and starting moves
---------------------------------------------------------------------------

local function zero()
	return table.create(N, 0)
end

-- What HeroMotion keeps per hero; the rest of the view belongs to HeroView.
function HeroMotion.attach(view)
	view.pose, view.from = zero(), zero()
	view.move, view.moveAt, view.moveTime = nil, -100, 1
	view.busyUntil = -100 -- a move that ordinary attacks may not interrupt
	view.attackAt, view.combo = -100, 0
	view.strikeAt, view.strikes = -100, 0
	view.cue, view.cueAt = nil, 0
	view.wind, view.pace, view.room = 0, 1, 1
	view.cheer = 0
	view.stride, view.running = 0, 0 -- run cycle, and how much of it shows
	view.moving, view.turning, view.lean, view.leanSpeed = false, 0, 0, 0
end

function HeroMotion.start(view, move, seconds: number?, lock: boolean?)
	local now = Effects.clock()
	-- start from wherever the hero is now, without unwinding whole turns
	for i = 1, N do
		local value = view.pose[i]
		view.from[i] = if ANGLE[i] then value - math.round(value / TURN) * TURN else value
	end
	view.move, view.moveAt, view.moveTime = move, now, seconds or move.time
	view.tracks = tracksOf(move, view.extraTurn)
	view.busyUntil = if lock then now + view.moveTime else -100
	view.cue = nil
	view.touched, view.orbited, view.arcAt, view.ghostAt = false, false, 1, 0
end

-- Plays a move a little later, unless something more important comes first.
function HeroMotion.later(view, move, delay: number)
	view.cue, view.cueAt = move, Effects.clock() + delay
end

function HeroMotion.playing(view): boolean
	return view.move ~= nil and Effects.clock() - view.moveAt < view.moveTime
end

-- The next move of the combo. Returns the seconds until the blow lands, and the pace (1 = unhurried).
function HeroMotion.attack(view): (number, number)
	local now = Effects.clock()
	local set = HeroMoves.attacks[view.heroId]
	local combo = set.forms[math.min(view.level, #set.forms)]
	local gap = now - view.attackAt
	if gap < TWICE then
		return view.wind, view.pace
	end
	view.attackAt = now
	view.combo = if gap > COMBO_BREAK then 1 else view.combo % #combo + 1
	local move = combo[view.combo]
	local room = gap * 0.95
	if move.big and room < move.time * TOO_FAST then
		view.combo = 1
		move = combo[1]
	end
	local seconds = math.clamp(room, SHORTEST, move.time)
	view.finisher = move.big == true
	view.pace = seconds / move.time
	view.wind = set.wind * view.pace
	if now >= view.busyUntil then
		HeroMotion.start(view, move, seconds)
	end
	return view.wind, view.pace
end

-- The blow of a player: three steps, then from the start. Returns the seconds until it lands.
function HeroMotion.strike(view): number
	local now = Effects.clock()
	local steps = HeroMoves.strikes[view.heroId]
	view.strikes = if now - view.strikeAt > STRIKE_BREAK then 1 else view.strikes % #steps + 1
	view.strikeAt = now
	HeroMotion.strikeStep[view.heroId] = view.strikes
	HeroMotion.start(view, steps[view.strikes], nil, true)
	return HeroMoves.STRIKE
end

-- The last step per hero, for the effects of the blow.
HeroMotion.strikeStep = {}
-- The view that attacked last. HeroSpecials gives it the move that belongs to the special.
HeroMotion.actor = nil :: any

function HeroMotion.special()
	local view = HeroMotion.actor
	if view then
		HeroMotion.start(view, HeroMoves.specials[view.heroId], nil, true)
	end
end

---------------------------------------------------------------------------
-- between the moves
---------------------------------------------------------------------------

local FLOATS = { WizardWisp = 1, BeeKeeperBea = 4 } -- from this form on the feet leave the ground

-- Breathing in is quicker than breathing out; now and then the weight goes to the other leg, and stays there.
local function idle(view, clock, out)
	local tense = clock - view.attackAt < READY
	local rate = if tense then 3.1 else 1.8
	local at = clock * rate + view.phase
	local breath = sin(at + 0.5 * sin(at))
	out[Y] += 0.06 + 0.06 * breath
	out[PITCH] += breath * 0.018 - (if tense then 0.07 else 0)
	out[ARM] += sin(at - 0.9) * 0.05 - (if tense then 0.08 else 0)
	out[ARM_Y] += 0.05 * sin(at - 0.6)
	local lean = math.clamp(sin(clock * 0.6 + view.phase * 2.3) * 5, -1, 1)
	lean *= 1.5 - 0.5 * lean * lean
	out[X] += 0.16 * lean
	out[ROLL] -= 0.05 * lean
	out[YAW] += 0.09 * lean
	local floats = FLOATS[view.heroId]
	if floats and view.level >= floats then
		out[Y] += 0.75 + 0.28 * sin(clock * 1.9 + view.phase)
		out[PITCH] -= 0.03
	end
	if view.winged then
		-- folded, with a quick shake every few seconds
		local shake = math.max(0, sin(clock * 0.9 + view.phase * 1.7) - 0.93) * 14
		out[WINGS] += breath * 0.1 + shake * (0.3 + 0.35 * sin(clock * 26))
		out[YAW] += 0.12 * math.clamp(sin(clock * 0.47 + view.phase) * 3, -1, 1)
	end
end

-- won: weapon to the sky. lost: bent over it.
local function mood(view, clock, dt, out)
	local goal = view.mood or 0
	view.cheer += math.clamp(goal - view.cheer, -dt * 3, dt * 3)
	local cheer = view.cheer
	if cheer > 0 then
		local pump = abs(sin(clock * 4.2 + view.phase))
		out[Y] += cheer * pump * 0.7
		out[PITCH] += cheer * (0.14 + 0.05 * pump)
		out[ARM_Y] += cheer * (1.5 + pump * 0.9)
		out[ARM] += cheer * 0.12
		out[WINGS] += cheer * (0.7 + 0.4 * sin(clock * 8.4 + view.phase))
	elseif cheer < 0 then
		local down = -cheer
		out[PITCH] -= down * (0.42 + 0.03 * sin(clock * 1.4 + view.phase))
		out[Y] -= down * 0.12
		out[ARM] -= down * 0.35
		out[ARM_Y] -= down * 0.6
		out[WINGS] -= down * 0.5
	end
end

-- A heavy run. stride goes up by pi per step; share is 0 standing, 1 running.
local function run(view, dt, out, free)
	local share, phase = view.running, view.stride
	-- leaning into a dash overshoots, and stopping throws the weight back
	local pull = (view.moving and 1 or 0) - view.lean
	view.leanSpeed += (pull * 190 - view.leanSpeed * 15) * dt
	view.lean += view.leanSpeed * dt
	out[PITCH] -= view.lean * 0.36
	out[ROLL] += math.clamp(view.turning * 0.075, -0.32, 0.32)
	if share < 0.02 then
		return
	end
	-- up fast, down like a weight
	out[Y] += abs(sin(phase)) ^ 0.7 * 0.95 * share
	out[PITCH] -= cos(phase * 2) * 0.07 * share
	out[YAW] += sin(phase) * 0.2 * share
	out[ROLL] += cos(phase) * 0.12 * share
	if free then
		out[ARM] += (sin(phase) * 0.6 - 0.35) * share
		out[ARM_Y] += abs(cos(phase)) * 0.4 * share
		out[WINGS] += sin(phase) * 0.6 * share
	end
end

-- Bent over, pulling at the chains.
local function stunned(clock, out)
	local pull = math.max(0, sin(clock * 5)) ^ 2
	out[X] += sin(clock * 47) * 0.07 * (0.3 + pull)
	out[Y] -= 0.12
	out[PITCH] += -0.34 + pull * 0.2
	out[ROLL] += sin(clock * 5) * 0.06
	out[ARM] += -0.2 + pull * 0.2
	out[WINGS] -= 0.5 - pull * 0.5
end

-- Adds the current move, `since` seconds after it started.
local function playMove(view, since, out)
	local pace = view.moveTime / view.move.time
	-- small jumps when there is no time for a big one
	add(view.tracks, math.max(since / pace, 0), out, FORM_SWING[view.level] * (0.45 + 0.55 * pace))
	if out[Z] < 0 then
		out[Z] *= view.room
	end
end

-- Fills view.pose for this moment. `now` is real time, for the chains.
function HeroMotion.sample(view, clock: number, now: number, dt: number)
	local out = view.pose
	if view.cue and clock >= view.cueAt and view.stunUntil <= now and not HeroMotion.playing(view) then
		HeroMotion.start(view, view.cue)
	end
	for i = 1, N do
		out[i] = 0
	end
	if view.stunUntil > now then
		stunned(clock, out)
		return
	end
	local move, since = view.move, clock - view.moveAt
	local playing = move ~= nil and since < view.moveTime
	if playing then
		playMove(view, since, out)
	else
		view.move = nil
	end
	idle(view, clock, out)
	mood(view, clock, dt, out)
	if view.driver or view.away then
		run(view, dt, out, not playing)
	end
	local share = since / math.min(BLEND, view.moveTime * 0.2)
	if share < 1 and move ~= nil and not move.cut then
		local left = 1 - share * share * (3 - 2 * share)
		for i = 1, N do
			out[i] += (view.from[i] - out[i]) * left
		end
	end
end

---------------------------------------------------------------------------
-- from numbers to frames
---------------------------------------------------------------------------

-- Offset of the body from the feet of the hero.
function HeroMotion.body(view, pose): CFrame
	local size, side = view.height / BUILT_FOR, view.side
	local body = CF(pose[X] * size * side, pose[Y] * size, pose[Z] * size)
		* ANG(pose[PITCH], pose[YAW] * side, pose[ROLL] * side)
	if pose[FLIP] ~= 0 then
		local middle = view.height * 0.5
		body *= CF(0, middle, 0) * ANG(pose[FLIP], 0, 0) * CF(0, -middle, 0)
	end
	return body
end

-- Heroes that were split have a whole right arm besides the weapon. The moves only say what the weapon does; the arm
-- turns in its shoulder towards where the hand has to be for that.
local THROWN = 3 -- studs of lift from which the weapon has left the hand
local function shoulder(view, turn, pose): CFrame
	local size, reach = view.height / BUILT_FOR, view.reach
	local tip = turn:VectorToWorldSpace(Vector3.new(0, if view.pole < 0 then -1 else 1, 0))
	local aside = math.sqrt(tip.X * tip.X + tip.Z * tip.Z)
	-- behind the head the hand goes up, in front of the body it stays at chest height
	local up = aside * (if tip.Z > 0.2 then 1.3 else 0.5)
	local length = reach.Magnitude
	local lift = math.min(pose[ARM_Y], THROWN) * size
	local goal = reach
		+ Vector3.new(tip.X * 0.9 * length, up * length + lift, tip.Z * 0.9 * length + pose[ARM_Z] * size)
	return if goal.Magnitude > 0.05 then CFrame.fromRotationBetweenVectors(reach, goal) else CFrame.identity
end

-- a weapon in either hand: how far above the middle of the arm its shoulder plate turns, how high the arms go
local PLATE, PAIR_HIGH = 0.16, 2.3

-- Turn of a joint around its own pivot.
function HeroMotion.joint(view, name: string, pose): CFrame
	local size, side = view.height / BUILT_FOR, view.side
	if view.pair and (name == "ArmR" or name == "ArmL" or name == "LimbR") then
		-- they can not be spun in the hands: where others lift and twirl, both go up in the air
		return ANG(math.clamp(math.max(pose[ARM], pose[ARM_Y] * 1.5), -0.6, PAIR_HIGH), 0, 0)
	elseif name == "ArmR" or name == "LimbR" then
		local turn = YXZ(pose[ARM], pose[ARM_YAW] * side, pose[ARM_ROLL] * side)
		if not view.reach then
			return CF(0, pose[ARM_Y] * size, pose[ARM_Z] * size) * turn
		end
		local arm = shoulder(view, turn, pose)
		if name == "LimbR" then
			return arm
		end
		local thrown = Vector3.new(0, math.max(0, pose[ARM_Y] - THROWN) * size, 0)
		return CF(arm * view.reach - view.reach + thrown) * turn
	elseif name == "WingL" then
		return ANG(0, 0, -pose[WINGS])
	elseif name == "WingR" then
		return ANG(0, 0, pose[WINGS])
	elseif name == "ArmL" then
		-- the free arm swings against the shoulders, helps to lift and to strike, and opens in the air
		local help = math.clamp(pose[ARM_Y] * 0.45, 0, 1.8) + math.clamp(pose[PITCH] * -0.9, 0, 0.8)
		return ANG(
			help - 0.7 * sin(pose[YAW]) * side - sin(view.stride) * 0.9 * view.running,
			0,
			-math.clamp(pose[Y] * 0.12, 0, 0.7) - math.clamp(pose[TALL] * -1.6, 0, 0.5)
		)
	end
	-- legs: a stride while running, a split in a lunge or a hard landing, pulled up in a jump
	local step = sin(view.stride) * 0.8 * view.running
		+ math.clamp(pose[Z] * -0.2, -0.75, 0.75)
		+ math.clamp(pose[TALL] * -2.4, 0, 0.6)
	local tuck = math.clamp(pose[Y] * 0.14, 0, 0.8)
	return ANG(if name == "LegL" then step + tuck else -step + tuck * 0.4, 0, 0)
end

function HeroMotion.stretch(pose): (number, number)
	local size = 1 + pose[GROW]
	return size * (1 - pose[TALL] * 0.55), size * (1 + pose[TALL])
end

-- Where the tip of the weapon is when the blow of the current move lands, relative to the feet.
local scratch = zero()
function HeroMotion.muzzle(view, wind: number): Vector3
	for i = 1, N do
		scratch[i] = 0
	end
	playMove(view, wind, scratch)
	local at = view.muzzle
	local arm = view.joints.ArmR
	if arm and view.pole ~= 0 then
		-- a pole points with its end, wherever it was held
		at = (arm.rest * HeroMotion.joint(view, "ArmR", scratch)) * Vector3.new(0, view.pole, 0)
	end
	return HeroMotion.body(view, scratch) * at
end

---------------------------------------------------------------------------
-- how the weapon is held
---------------------------------------------------------------------------

local function weaponBox(arm, frame, height)
	local mesh = arm:FindFirstChildWhichIsA("BasePart")
	if not mesh then
		return nil, 0
	end
	return frame:PointToObjectSpace(mesh.Position), mesh.Size.Y / height
end

local WIDE = 0.6 -- share of the height
local function weaponWidth(arm)
	return (arm:FindFirstChildWhichIsA("BasePart") :: BasePart).Size.X
end

-- The weapon arm of most models is only the weapon, so it has to turn in the hand and not around the shoulder.
-- A gun (flat and long) does rest on the shoulder and keeps its own pivot. Fills in how the view holds it:
-- side (1 right, -1 left), extraTurn and pole (from the hand to the end that hits, negative is downwards).
function HeroMotion.grip(view, arm: Model, frame: CFrame)
	local height = view.height
	local centre, tall = weaponBox(arm, frame, height)
	view.side = if centre and centre.X < -0.05 * height then -1 else 1
	view.extraTurn, view.pole, view.reach, view.pair = 0, 0, nil, false
	local half = tall * height / 2
	local limb = view.model:FindFirstChild("LimbR") :: Model?
	local hold = height * 0.48
	if limb then
		local mesh = limb:FindFirstChildWhichIsA("BasePart") :: BasePart
		-- the hand is at the lower end of the arm
		hold = frame:PointToObjectSpace(mesh.Position).Y - mesh.Size.Y * 0.38
	end
	if limb and centre and weaponWidth(arm) > height * WIDE then
		-- one mesh with something in either hand: both arms and the weapons turn together around the shoulders
		-- on one axis through the middle of the shoulder plates, or the plates would come off the torso
		local other = view.model:FindFirstChild("ArmL") :: Model?
		local plate = (other or limb):FindFirstChildWhichIsA("BasePart") :: BasePart
		local z = frame:PointToObjectSpace(limb.WorldPivot.Position).Z
		local high = frame:PointToObjectSpace(plate.Position).Y + plate.Size.Y * PLATE
		view.pair, view.extraTurn, view.pole = true, pi, centre.Y - high
		arm.WorldPivot = frame * CF(centre.X, high, z)
		for _, one in { limb, other } do
			if one then
				local x = frame:PointToObjectSpace(one.WorldPivot.Position).X
				one.WorldPivot = frame * CF(x, high, z)
			end
		end
		return
	elseif not centre or tall < 0.3 then
		if limb and centre then
			arm.WorldPivot = frame * CF(centre.X, centre.Y, centre.Z)
			view.reach = arm.WorldPivot.Position - limb.WorldPivot.Position
			view.reach = frame:VectorToObjectSpace(view.reach)
		end
		return
	elseif view.heroId == "PiratePip" then
		-- a cannon in place of the arm: it hangs down and has to come up before every shot
		view.extraTurn = pi / 2
		view.pole = centre.Y - half - frame:PointToObjectSpace(arm:GetPivot().Position).Y
		return
	end
	local hand = math.clamp(hold, centre.Y - half * 0.85, centre.Y + half * 0.85)
	if view.heroId == "BlacksmithBerta" and centre.Y < height * 0.45 then
		-- a hammer that is held head down
		view.extraTurn, view.pole = pi, centre.Y - half - hand
	else
		view.pole = centre.Y + half - hand
	end
	arm.WorldPivot = frame * CF(centre.X, hand, centre.Z)
	if limb then
		view.reach = frame:PointToObjectSpace(arm.WorldPivot.Position)
			- frame:PointToObjectSpace(limb.WorldPivot.Position)
	end
end

return HeroMotion
