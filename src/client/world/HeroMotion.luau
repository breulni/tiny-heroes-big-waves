-- How heroes move: one attack move per hero, a run for a hero that a player became, and being stunned.
-- Everything is an offset from the resting pose. Models face -Z; positive X rotation leans the body back and
-- lifts the weapon arm forward and up.
local HeroMotion = {}

local CF, ANG = CFrame.new, CFrame.Angles
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi

-- Weight comes from the timing: slow wind up to `up`, a snap to `down` at `release`, a short freeze there, slow recovery.
local function swing(t, release, up, down)
	local loaded = release * 0.72
	if t < loaded then
		return up * sin(t / loaded * pi / 2)
	elseif t < release then
		local k = (t - loaded) / (release - loaded)
		return up + (down - up) * k * k
	end
	local k = math.max(0, (t - release) / (1 - release) - 0.22) / 0.78
	return down * (1 - k * k * (3 - 2 * k))
end

-- time in seconds; release = share of it at which the blow lands or the shot leaves.
-- pose(t) returns body, arm and how far wings are raised.
local moves = {
	-- hurls the loaf overhand with his whole body
	BakerBram = {
		time = 0.62,
		release = 0.42,
		pose = function(t)
			return CF(0, swing(t, 0.42, 0.25, 0), swing(t, 0.42, 0.5, -0.9)) * ANG(
				swing(t, 0.42, 0.24, -0.32),
				swing(t, 0.42, -0.4, 0.35),
				0
			),
				ANG(swing(t, 0.42, 1.1, -1.1), 0, 0)
		end,
	},
	-- throws the harpoon side-on, then heaves back on the chain
	FisherFinn = {
		time = 0.58,
		release = 0.32,
		pose = function(t)
			local heave = if t > 0.5 then sin((t - 0.5) / 0.5 * pi) else 0
			return CF(0, 0, swing(t, 0.32, 0.5, -0.8) + heave * 0.9) * ANG(
				swing(t, 0.32, 0.2, -0.3) + heave * 0.32,
				swing(t, 0.32, -0.55, 0.3),
				0
			),
				ANG(swing(t, 0.32, 0.8, -1.35) + heave * 0.7, 0, 0)
		end,
	},
	-- rises, then sends the swarm with an outstretched arm
	BeeKeeperBea = {
		time = 0.46,
		release = 0.34,
		pose = function(t)
			local lift = sin(t * pi)
			return CF(0, lift * 0.55, swing(t, 0.34, 0.2, -0.5)) * ANG(
				swing(t, 0.34, 0.16, -0.24),
				0,
				sin(t * pi * 2) * 0.06
			),
				ANG(swing(t, 0.34, 0.6, -1.2), 0, 0)
		end,
	},
	-- war hammer over the head and through the ground
	BlacksmithBerta = {
		time = 0.5,
		release = 0.5,
		pose = function(t, hanging)
			return CF(0, swing(t, 0.5, 0.7, -0.15), swing(t, 0.5, 0.3, -0.8)) * ANG(
				swing(t, 0.5, 0.24, -0.34),
				swing(t, 0.5, -0.25, 0.15),
				0
			),
				if hanging then ANG(swing(t, 0.5, 2.8, 0.5), 0, 0) else ANG(swing(t, 0.5, 0.9, -1.25), 0, 0)
		end,
	},
	-- plants the staff: the ground answers
	GardenerGwen = {
		time = 0.85,
		release = 0.36,
		pose = function(t)
			return CF(0, swing(t, 0.36, 0.8, -0.1), swing(t, 0.36, 0.1, -0.35)) * ANG(
				swing(t, 0.36, 0.18, -0.3),
				0,
				0
			),
				CF(0, swing(t, 0.36, 1.1, -0.2), 0) * ANG(swing(t, 0.36, 0.25, -0.1), 0, 0)
		end,
	},
	-- braces, fires, and is thrown back by the gun
	PiratePip = {
		time = 0.8,
		release = 0.2,
		pose = function(t)
			local kick = if t < 0.2 then 0 else (1 - (t - 0.2) / 0.8) ^ 2
			local brace = if t < 0.2 then sin(t / 0.2 * pi / 2) else math.max(0, 1 - (t - 0.2) * 6)
			return CF(0, -brace * 0.12, kick * 1.5 - brace * 0.3) * ANG(kick * 0.34 - brace * 0.14, 0, 0),
				ANG(kick * 0.75, 0, 0)
		end,
	},
	-- floats up, arm to the sky, then throws the storm down
	WizardWisp = {
		time = 0.56,
		release = 0.38,
		pose = function(t)
			local lift = sin(math.min(t * 1.4, 1) * pi)
			return CF(0, lift * 1.2, swing(t, 0.38, 0.25, -0.6)) * ANG(swing(t, 0.38, 0.26, -0.3), 0, 0),
				CF(0, swing(t, 0.38, 0.9, 0), 0) * ANG(swing(t, 0.38, 0.5, -1.2), 0, 0)
		end,
	},
	-- rears up with spread wings, then the neck snaps forward
	DragonPupDodo = {
		time = 0.55,
		release = 0.32,
		pose = function(t)
			return CF(0, swing(t, 0.32, 0.8, 0.1), swing(t, 0.32, 0.6, -0.9)) * ANG(
				swing(t, 0.32, 0.38, -0.2),
				0,
				0
			),
				CFrame.identity,
				swing(t, 0.32, 0.9, -0.25)
		end,
	},
}

local FALLBACK = {
	time = 0.4,
	release = 0.4,
	pose = function(t)
		return ANG(swing(t, 0.4, 0.2, -0.3), 0, 0), ANG(swing(t, 0.4, 0.8, -0.9), 0, 0)
	end,
}

local function weaponBox(arm, frame, height)
	local mesh = arm:FindFirstChildWhichIsA("BasePart")
	if not mesh then
		return nil, 0
	end
	return frame:PointToObjectSpace(mesh.Position), mesh.Size.Y / height
end

-- The weapon arm of most models is only the weapon, so it has to turn in the hand and not around the shoulder.
-- A gun (flat and long) does rest on the shoulder and keeps its own pivot. Returned relative to the hero.
function HeroMotion.grip(arm: Model, frame: CFrame, height: number): CFrame
	local centre, tall = weaponBox(arm, frame, height)
	if not centre or tall < 0.3 then
		return frame:ToObjectSpace(arm:GetPivot())
	end
	local half = tall * height / 2
	local hand = math.clamp(height * 0.48, centre.Y - half * 0.85, centre.Y + half * 0.85)
	return CF(centre.X, hand, centre.Z)
end

-- A hammer that is held head down swings up and over; anything else chops forward.
function HeroMotion.hangs(arm: Model, frame: CFrame, height: number): boolean
	local centre = weaponBox(arm, frame, height)
	return centre ~= nil and centre.Y < height * 0.45
end

function HeroMotion.get(heroId)
	return moves[heroId] or FALLBACK
end

-- A heavy run. phase goes up by pi per step.
function HeroMotion.run(phase: number, share: number): (CFrame, CFrame, number)
	local step = abs(sin(phase))
	return CF(0, step * 0.75 * share, 0) * ANG(
		(-0.24 - cos(phase * 2) * 0.06) * share,
		sin(phase) * 0.14 * share,
		cos(phase) * 0.09 * share
	),
		ANG(sin(phase) * 0.75 * share, 0, 0),
		sin(phase) * 0.6 * share
end

-- Bent over, pulling at the chains.
function HeroMotion.stunned(clock: number): (CFrame, CFrame, number)
	local pull = math.max(0, sin(clock * 5)) * 0.12
	return CF(sin(clock * 47) * 0.05, -0.12, 0) * ANG(-0.3 + pull, 0, sin(clock * 5) * 0.05),
		ANG(-0.15 + pull, 0, 0),
		-0.5
end

return HeroMotion
