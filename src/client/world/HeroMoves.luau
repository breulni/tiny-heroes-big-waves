-- Every move a hero can make, as plain data for HeroMotion.
--
-- A move is a list of keys(seconds, ease, { channel = value }). A key only holds the channels it changes, so
-- a weapon can lag behind the body; only the keys of one channel have to be in order. After the last key everything returns to rest at `time`.
-- Channels, in studs for a hero of 9 studs high and in radians:
--   x, y, z       the body; -z is towards the target
--   pitch         leaning; negative is forward        yaw, roll   turning and tilting
--   flip          a somersault around the middle      wings       how far the wings are raised
--   arm, armYaw, armRoll, armY, armZ   the weapon in the hand; arm negative is a chop forward, -pi/2 is level
--   tall          stretch (positive) or squash        grow        larger or smaller as a whole
-- Written for a weapon on the right side; HeroMotion mirrors it for a hero that holds it on the left.
-- Other fields:
--   big           the finisher of a combo: skipped when attacks follow each other too fast to read it
--   arcs          light behind the weapon: at, time, roll of the plane (0 flat, pi/2 upright), from and to in
--                 radians from straight ahead (positive is right), size and y as share of the height
--   ghosts        { from, to }: leaves after images behind
--   touch         seconds at which the feet hit the ground again
--   skid          { from, to }: dust and sparks under sliding heels
--   orbit         sparks circle the hero while the spell builds up
--   cut           starts at once in its first pose instead of blending out of the previous one
local HeroMoves = {}

local pi = math.pi
local TURN = pi * 2

local function key(at: number, ease: string, pose)
	return { at = at, ease = ease, pose = pose }
end

-- The same pose a little later: the blow bites before the body moves on.
local function hold(one, seconds)
	return key(one.at + seconds, "line", one.pose)
end

-- Horizontal blow with the whole body behind it. side 1 goes from right to left, -1 comes back.
local function sweep(wind, time, side, reach)
	local hit = key(wind, "snap", {
		yaw = 0.75 * side,
		x = -0.3 * side,
		z = -reach,
		pitch = -0.28,
		roll = -0.1 * side,
		arm = -1.5,
		armYaw = 0.8 * side,
		armZ = -0.8,
	})
	return {
		time = time,
		keys = {
			key(wind * 0.6, "out", {
				yaw = -1.05 * side,
				x = 0.4 * side,
				z = 0.7,
				pitch = 0.12,
				roll = 0.16 * side,
				arm = -1.2,
				armYaw = -1.3 * side,
				armY = 0.5,
			}),
			hit,
			hold(hit, 0.05),
			key(wind + 0.14, "out", { yaw = 1.05 * side, arm = -1.4, armYaw = 1.35 * side, armY = 0 }),
		},
		arcs = {
			{ at = wind * 0.7, time = wind * 0.4, roll = 0.28 * side, from = 2.3 * side, to = -1.5 * side },
		},
	}
end

-- Over the head and down.
local function chop(wind, time, reach)
	local hit = key(wind, "snap", { y = 0, z = -reach, pitch = -0.48, arm = -1.7, armY = -0.3, armZ = -0.8 })
	return {
		time = time,
		keys = {
			key(wind * 0.62, "out", { y = 1.1, z = 0.6, pitch = 0.4, arm = 1.15, armY = 1.1 }),
			hit,
			hold(hit, 0.07),
			key(wind + 0.16, "out", { pitch = -0.3, arm = -1.35, armY = 0.3 }),
		},
		arcs = { { at = wind * 0.68, time = wind * 0.4, roll = 1.45, from = 2.1, to = -0.5 } },
	}
end

-- Like a chop, but something leaves the weapon at its highest speed; the swing goes on without it.
local function throwing(wind, time, reach)
	local move = chop(wind, time, reach)
	move.keys = {
		key(wind * 0.62, "out", { y = 1, z = 0.9, pitch = 0.46, arm = 1.25, armY = 1 }),
		key(wind, "snap", { z = -reach, pitch = -0.2, arm = -0.85, armY = 0.6, armZ = -0.8 }),
		key(wind + 0.07, "out", { y = 0, pitch = -0.52, arm = -1.8, armY = -0.2 }),
		key(wind + 0.17, "line", { pitch = -0.5, arm = -1.75 }),
	}
	return move
end

-- A full turn with the weapon stretched out; hits on the way round.
local function whirl(wind, time, side, reach)
	local out = { yaw = (TURN + 0.4) * side, arm = -1.5, armYaw = 0.5 * side }
	return {
		time = time,
		keys = {
			key(
				wind * 0.3,
				"out",
				{ yaw = -0.7 * side, pitch = 0.05, arm = -1.35, armYaw = -0.7 * side, armZ = -0.8, y = -0.1 }
			),
			key(wind, "line", { yaw = (TURN + 0.2) * side, y = 0.6, z = -reach, pitch = -0.16, arm = -1.5 }),
			key(wind + 0.1, "out", { yaw = out.yaw, arm = out.arm, armYaw = out.armYaw, y = 0 }),
		},
		arcs = {
			{ at = wind * 0.35, time = wind * 0.45, roll = 0.1 * side, from = 2.6 * side, to = -0.4 * side },
			{ at = wind * 0.7, time = wind * 0.45, roll = 0.1 * side, from = 0.2 * side, to = -2.8 * side },
		},
	}
end

-- Jumps, hangs for a blink, and comes down with everything. turns = somersaults on the way.
local function leap(wind, time, high, reach, turns)
	local hit = key(wind, "snap", {
		y = 0,
		z = -reach,
		pitch = -0.62,
		arm = -1.8,
		armY = -0.5,
		armZ = -0.8,
		tall = -0.18,
		flip = -TURN * turns,
	})
	return {
		time = time,
		big = true,
		keys = {
			key(wind * 0.12, "out", { y = -0.2, flip = 0, tall = -0.1 }),
			key(wind * 0.68, "out", {
				y = high,
				z = -reach * 0.35,
				pitch = 0.42,
				arm = 1.3,
				armY = 1.2,
				tall = 0.1,
				flip = -TURN * turns * 0.55,
			}),
			hit,
			hold(hit, 0.1),
			key(wind + 0.22, "back", { pitch = -0.2, arm = -1.2, tall = 0.05, z = -reach * 0.7 }),
		},
		arcs = {
			{ at = wind * 0.66, time = wind * 0.4, roll = 1.5, from = 2.5, to = -0.6, size = 0.95 },
		},
		touch = wind,
	}
end

---------------------------------------------------------------------------
-- attacks: wind = seconds until the blow lands or the shot leaves, the same for every move of a hero.
-- forms = the combo per form; the last list also counts for higher forms.
---------------------------------------------------------------------------

local attacks = {}

-- Slings molten stone off the end of a long iron peel.
do
	local W = 0.26
	local hurl = throwing(W, 0.85, 1.3)
	-- a hammer thrower's turn, the stone leaves on the way round
	local sling = whirl(W, 0.95, 1, 1)
	local vault = leap(W, 1.05, 4.6, 2, 0)
	local over = leap(W, 1.1, 5.6, 2, 1)
	attacks.BakerBram =
		{ wind = W, forms = { { hurl, sling }, { hurl, sling, vault }, { sling, hurl, over } } }
end

-- Spears, leans into the chain, and dashes through on the third.
do
	local W = 0.186
	local function thrust(side)
		local hit = key(
			W,
			"snap",
			{ z = -2.4, yaw = 0.35 * side, pitch = -0.36, arm = -1.55, armY = 0.6, armZ = -2.6 }
		)
		return {
			time = 0.9,
			keys = {
				key(
					W * 0.6,
					"out",
					{ z = 1.3, yaw = -0.8 * side, pitch = 0.16, arm = -1.4, armY = 1, armZ = 1.7 }
				),
				hit,
				hold(hit, 0.07),
				-- the chain is tight: heave it back
				key(0.5, "out", { z = 1.3, yaw = -0.45 * side, pitch = 0.42, arm = -1.1, armZ = 1 }),
				key(0.62, "line", { pitch = 0.38 }),
			},
			arcs = {
				{ at = W * 0.62, time = W * 0.4, roll = 0.5 * side, from = 1.7 * side, to = -0.2 * side },
			},
		}
	end
	local function throw()
		local move = throwing(W, 0.9, 1.8)
		table.insert(move.keys, key(0.5, "out", { z = 1.2, pitch = 0.34, arm = -0.5 }))
		return move
	end
	local function dash(turns)
		local stab =
			key(W, "snap", { z = -6.2, y = 0, pitch = -0.62, yaw = 0.2, arm = -1.6, armY = 0.4, armZ = -2.6 })
		return {
			time = 1.15,
			big = true,
			keys = {
				key(
					W * 0.5,
					"out",
					{ z = 1.6, y = -0.2, pitch = -0.2, yaw = -0.7, arm = -1.5, armY = 0.6, armZ = 1.8 }
				),
				stab,
				hold(stab, 0.12),
				-- springs back to where he stood
				key(W + 0.14, "line", { flip = 0 }),
				key(0.52, "out", { y = 3, z = -2.5, pitch = 0.1, arm = -0.7 }),
				key(0.76, "snap", { y = 0, z = 0.6, pitch = 0.2, flip = TURN * turns, arm = -0.3 }),
			},
			arcs = { { at = W * 0.6, time = W * 0.4, roll = 1.2, from = 1.5, to = -0.15, size = 0.9 } },
			ghosts = { W * 0.55, W + 0.05 },
			touch = 0.76,
		}
	end
	attacks.FisherFinn = {
		wind = W,
		forms = {
			{ thrust(1), throw() },
			{ thrust(1), thrust(-1), dash(0) },
			{ thrust(1), throw(), dash(1) },
		},
	}
end

-- Conducts the swarm: every stroke of the staff is an order.
do
	local W = 0.156
	local function order(side)
		local go = key(
			W,
			"snap",
			{ y = 0.9, z = -1, yaw = 0.4 * side, pitch = -0.26, arm = -1.35, armYaw = 0.5 * side, armZ = -1 }
		)
		return {
			time = 0.6,
			keys = {
				key(
					W * 0.55,
					"out",
					{ y = 0.5, z = 0.4, yaw = -0.7 * side, pitch = 0.2, arm = 0.5, armYaw = -0.9 * side }
				),
				go,
				hold(go, 0.06),
				key(W + 0.16, "out", { yaw = 0.6 * side, armYaw = 0.9 * side, y = 0.5 }),
			},
			arcs = { { at = W * 0.6, time = W * 0.5, roll = 0.75 * side, from = 1.9 * side, to = -1 * side } },
		}
	end
	local down = key(W, "snap", { y = 1.6, z = -1.2, pitch = -0.4, arm = -1.65, armZ = -1.2 })
	-- up in the air with a turn, then the whole hive comes down
	local rise = {
		time = 0.62,
		big = true,
		keys = {
			key(W * 0.7, "out", { y = 3.2, pitch = 0.3, yaw = TURN * 0.7, arm = 0.9, armY = 1 }),
			down,
			hold(down, 0.08),
			key(W, "line", { yaw = TURN }),
			key(0.44, "snap", { y = 0, pitch = -0.1 }),
		},
		arcs = {
			{ at = 0.02, time = W * 0.7, roll = 0.12, from = 2.8, to = -2.4, y = 0.75 },
			{ at = W * 0.7, time = W * 0.5, roll = 1.5, from = 2, to = -0.5 },
		},
		touch = 0.44,
	}
	attacks.BeeKeeperBea = {
		wind = W,
		forms = {
			{ order(1), order(-1) },
			{ order(1), order(-1), order(1), rise },
			{ order(1), order(-1), rise },
		},
	}
end

-- Left, right, and the fourth one breaks the road.
do
	local W = 0.25
	local right, left = sweep(W, 0.56, 1, 1.4), sweep(W, 0.56, -1, 1.4)
	local spin = whirl(W, 0.56, 1, 1.6)
	local down = chop(W, 0.56, 1.6)
	attacks.BlacksmithBerta = {
		wind = W,
		forms = {
			{ right, left, down },
			{ right, left, right, leap(W, 0.62, 5, 2.6, 0) },
			{ right, left, spin, leap(W, 0.66, 6, 2.8, 1) },
			{ right, spin, left, leap(W, 0.7, 7, 3, 1) },
		},
	}
end

-- Drives the staff into the earth, or rips the roots up out of it.
do
	local W = 0.306
	local down = key(
		W,
		"snap",
		{ y = -0.1, z = -0.9, pitch = -0.4, armY = -1.3, armZ = -1.6, arm = -0.25, tall = -0.08 }
	)
	local plant = {
		time = 1.25,
		keys = {
			key(W * 0.66, "out", { y = 1.5, z = 0.3, pitch = 0.32, armY = 3, armZ = -0.8, arm = 0.2 }),
			down,
			hold(down, 0.3),
			-- wrenches it free with a turn of the shoulders
			key(0.82, "back", { pitch = 0.16, armY = 0.7, arm = 0.2, yaw = -0.25, tall = 0 }),
		},
		arcs = {},
	}
	local up = key(
		W,
		"snap",
		{ y = 0.9, z = -0.6, pitch = 0.36, yaw = 0.55, arm = 0.5, armYaw = 0.5, armY = 1.6, armZ = -1 }
	)
	local rip = {
		time = 1.15,
		keys = {
			key(
				W * 0.6,
				"out",
				{ y = -0.25, z = -0.6, pitch = -0.5, yaw = -0.75, arm = -2.1, armYaw = -0.7, armZ = -1.2 }
			),
			up,
			hold(up, 0.12),
			key(W + 0.34, "smooth", { y = 0, arm = 0.3, armY = 0.8 }),
		},
		arcs = { { at = W * 0.62, time = W * 0.45, roll = 1.1, from = -0.8, to = 2.1, size = 0.85 } },
	}
	local whirling = whirl(W, 1.1, -1, 0.8)
	local stomp = leap(W, 1.3, 4.8, 1.4, 0)
	attacks.GardenerGwen =
		{ wind = W, forms = { { plant, rip }, { plant, rip, whirling }, { rip, whirling, stomp } } }
end

-- The gun is stronger than the gunner.
do
	local W = 0.16
	local function brace(turn)
		return key(
			W,
			"out",
			{ y = -0.15, z = -0.6, yaw = turn or 0, pitch = -0.16, arm = -0.04, tall = -0.05 }
		)
	end
	-- pushed back over the ground, heels dug in, then a stride forward again
	local slide = {
		time = 1.2,
		keys = {
			brace(),
			key(W + 0.05, "out", { pitch = 0.5, arm = 0.95, y = 0.35, tall = 0.03 }),
			key(W + 0.22, "out", { z = 3.4, yaw = -0.35 }),
			key(W + 0.3, "smooth", { pitch = 0.24, arm = 0.5, y = 0 }),
			key(0.7, "line", { z = 3.2, pitch = 0.1 }),
			key(0.95, "smooth", { z = 0.6, pitch = -0.14, arm = -0.08, yaw = -0.1 }),
		},
		arcs = {},
		skid = { W + 0.02, W + 0.22 },
	}
	-- lets the kick throw him around
	local spun = {
		time = 1.25,
		keys = {
			brace(0.15),
			key(W + 0.04, "out", { pitch = 0.3, arm = 0.8 }),
			key(W + 0.12, "out", { y = 1.4 }),
			key(W + 0.3, "snap", { y = 0 }),
			key(W + 0.36, "out", { yaw = -TURN - 0.25, z = 2.6, arm = 0.2, pitch = -0.12 }),
			key(0.8, "line", { z = 2.4, yaw = -TURN - 0.2 }),
			key(1, "smooth", { z = 0.4 }),
		},
		arcs = {
			{ at = W + 0.03, time = 0.13, roll = -0.1, from = -0.4, to = 2.7, size = 0.6 },
			{ at = W + 0.14, time = 0.13, roll = -0.1, from = -2.8, to = -0.1, size = 0.6 },
		},
		touch = W + 0.3,
	}
	-- fires off the hip while jumping back: a somersault and a long slide
	local vault = {
		time = 1.45,
		big = true,
		keys = {
			key(W * 0.4, "out", { y = -0.2, pitch = -0.1 }),
			key(W, "out", { y = 1.8, pitch = -0.24, z = -0.3, flip = 0 }),
			key(W + 0.18, "out", { y = 5, arm = 0.8 }),
			key(W + 0.44, "snap", { y = 0, pitch = -0.4, arm = 0.1 }),
			key(W + 0.44, "line", { flip = TURN, z = 3.4 }),
			key(W + 0.62, "out", { z = 4.4, pitch = -0.3 }),
			key(1.05, "smooth", { z = 3, pitch = 0.05 }),
			key(1.25, "smooth", { z = 0.5 }),
		},
		arcs = {},
		touch = W + 0.44,
		skid = { W + 0.45, W + 0.62 },
	}
	attacks.PiratePip = { wind = W, forms = { { slide, spun }, { slide, spun, vault } } }
end

-- Rises when he casts; the staff decides where the sky comes down.
do
	local W = 0.213
	local down = key(W, "snap", { y = 2.2, z = -1.3, pitch = -0.38, arm = -1.5, armY = 0.4, armZ = -1.2 })
	local cast = {
		time = 0.85,
		keys = {
			key(W * 0.62, "out", { y = 2.4, z = 0.5, pitch = 0.36, arm = 0.8, armY = 2 }),
			down,
			hold(down, 0.08),
			key(0.55, "smooth", { y = 0.9, pitch = -0.1, arm = -0.6 }),
		},
		arcs = { { at = W * 0.65, time = W * 0.42, roll = 1.4, from = 2, to = -0.4 } },
	}
	local function lash(side)
		local move = sweep(W, 0.85, side, 0.9)
		move.keys[1].pose.y, move.keys[2].pose.y = 1.4, 1.7
		return move
	end
	local thrown = key(W, "snap", { y = 4.4, z = -1.4, pitch = -0.6, arm = -1.7, armY = 0.2, armZ = -1.4 })
	local tempest = {
		time = 1.1,
		big = true,
		orbit = true,
		keys = {
			key(W * 0.75, "out", { y = 4.8, pitch = 0.4, arm = 0.6, armY = 2.6, yaw = -TURN * 0.8 }),
			thrown,
			hold(thrown, 0.14),
			key(W, "line", { yaw = -TURN }),
			key(0.8, "snap", { y = 0, pitch = 0.05, arm = -0.2 }),
		},
		arcs = {
			{ at = 0.03, time = W * 0.6, roll = 0.15, from = -2.8, to = 2.4, y = 0.7 },
			{ at = W * 0.72, time = W * 0.45, roll = 1.5, from = 2.3, to = -0.5, y = 0.8, size = 0.95 },
		},
		touch = 0.8,
	}
	attacks.WizardWisp =
		{ wind = W, forms = { { cast, lash(1) }, { cast, lash(1), lash(-1) }, { cast, lash(1), tempest } } }
end

-- Sweeps the fire from side to side, and takes to the air for the fourth breath.
do
	local W = 0.176
	local function breath(side)
		return {
			time = 0.6,
			keys = {
				key(W * 0.65, "out", { y = 0.8, z = 1, pitch = 0.42, yaw = -0.35 * side, wings = 1.1 }),
				key(W, "snap", { y = 0, z = -1.4, pitch = -0.24, yaw = -0.3 * side, wings = -0.35 }),
				key(W + 0.24, "line", { yaw = 0.42 * side, z = -1.1, pitch = -0.2, wings = -0.1 }),
			},
			arcs = {},
		}
	end
	local function dive(high)
		return {
			time = 0.95,
			big = true,
			keys = {
				key(W * 0.45, "out", { wings = 1.3, tall = 0.06 }),
				key(W * 0.9, "snap", { wings = -0.7 }),
				key(W, "out", { y = high, z = 0.8, pitch = -0.42, yaw = -0.3 }),
				key(W + 0.14, "out", { wings = 0.9 }),
				key(W + 0.26, "snap", { wings = -0.6 }),
				key(W + 0.32, "line", { y = high * 0.92, z = 0.2, pitch = -0.36, yaw = 0.35 }),
				key(W + 0.42, "out", { wings = 1.2 }),
				key(W + 0.52, "snap", { y = 0, z = -0.6, pitch = -0.2, tall = -0.12, wings = 0.5 }),
				key(W + 0.6, "line", { tall = -0.12, pitch = -0.2 }),
			},
			arcs = {},
			touch = W + 0.52,
		}
	end
	attacks.DragonPupDodo = {
		wind = W,
		forms = {
			{ breath(1), breath(-1) },
			{ breath(1), breath(-1), breath(1), dive(4) },
			{ breath(1), breath(-1), dive(5.5) },
		},
	}
end

HeroMoves.attacks = attacks

---------------------------------------------------------------------------
-- specials: timed to the effects in HeroSpecials
---------------------------------------------------------------------------

local slam = key(0.62, "snap", { y = 0, z = -1.6, pitch = -0.6, arm = -1.8, armZ = -0.8, tall = -0.16 })
local plantAt = key(0.12, "snap", { y = -0.1, pitch = -0.42, armY = -1.3, armZ = -1.6, tall = -0.1 })

HeroMoves.specials = {
	-- calls the meteor with a raised peel and brings it down with it
	BakerBram = {
		time = 1.25,
		keys = {
			key(0.14, "out", { y = -0.3, pitch = -0.2, arm = -0.4, tall = -0.1 }),
			key(0.36, "back", { y = 1.8, pitch = 0.42, arm = 0.35, armY = 3, tall = 0.1 }),
			key(0.5, "line", { y = 2.2, pitch = 0.46, arm = 1.2 }),
			slam,
			hold(slam, 0.18),
			key(0.98, "back", { pitch = 0.08, arm = 0.1, tall = 0.03 }),
		},
		arcs = { { at = 0.5, time = 0.13, roll = 1.5, from = 2.3, to = -0.6, size = 1 } },
		touch = 0.62,
	},
	-- hooks the deep and hauls the kraken up
	FisherFinn = {
		time = 1.3,
		keys = {
			key(0.1, "out", { y = 1.6, pitch = 0.3, armY = 2.4 }),
			key(0.2, "snap", { y = -0.1, z = -1.4, pitch = -0.6, armY = -1.4, armZ = -1.8, arm = -0.4 }),
			key(0.36, "line", { pitch = -0.56, armY = -1.4, armZ = -1.8, arm = -0.4 }),
			key(0.55, "back", { y = 0.9, z = 1.8, pitch = 0.62, armY = 2.6, armZ = 0.2, arm = 0.7 }),
			key(0.85, "line", { y = 0, z = 1.7, pitch = 0.5, armY = 2.2, arm = 0.6 }),
		},
		arcs = { { at = 0.4, time = 0.16, roll = 1.4, from = -0.9, to = 2.2, size = 1 } },
	},
	-- hangs in the middle of her own swarm
	BeeKeeperBea = {
		time = 2.3,
		keys = {
			key(0.08, "out", { y = -0.2, tall = -0.1 }),
			key(0.3, "out", { y = 4.6, pitch = 0.2, armY = 2, arm = 0.2, tall = 0.06 }),
			key(0.5, "line", { tall = 0 }),
			key(1.75, "line", { y = 4.2, yaw = TURN * 2, pitch = 0.14, armY = 2, arm = 0.2 }),
			key(2, "snap", { y = 0, pitch = -0.3, armY = 0, tall = -0.1 }),
		},
		arcs = {
			{ at = 0.05, time = 0.18, roll = 0.1, from = 2.8, to = -2.4, size = 1, y = 0.7 },
			{ at = 0.3, time = 0.2, roll = -0.1, from = 2.4, to = -2.8, size = 1, y = 0.9 },
		},
		touch = 2,
	},
	-- jumps as high as the anvil falls
	BlacksmithBerta = {
		time = 1.15,
		keys = {
			key(0.06, "out", { y = -0.3, tall = -0.14 }),
			key(0.26, "out", { y = 9, pitch = 0.4, arm = 1.3, armY = 1.4, tall = 0.12, flip = -TURN * 0.6 }),
			key(
				0.42,
				"snap",
				{ y = 0, z = -2, pitch = -0.64, arm = -1.85, flip = -TURN, tall = -0.22, armZ = -0.8 }
			),
			key(0.64, "line", { y = 0, z = -2, pitch = -0.62, arm = -1.8, tall = -0.2 }),
			key(0.9, "back", { pitch = 0.05, arm = -0.2, tall = 0.05 }),
		},
		arcs = { { at = 0.28, time = 0.15, roll = 1.5, from = 2.5, to = -0.6, size = 1.1 } },
		ghosts = { 0.1, 0.42 },
		touch = 0.42,
	},
	-- both hands on the staff, and the forest obeys
	GardenerGwen = {
		time = 1.5,
		keys = {
			key(0.05, "out", { y = 0.8, armY = 2, pitch = 0.2 }),
			plantAt,
			key(0.7, "line", { y = -0.1, pitch = -0.46, armY = -1.3, armZ = -1.6, tall = -0.1 }),
			key(1, "back", { y = 0.7, pitch = 0.4, armY = 2.4, armZ = -0.4, tall = 0.06 }),
			key(1.2, "line", { pitch = 0.34, armY = 2.2 }),
		},
		arcs = {},
		touch = 0.12,
	},
	-- points the battery at them: one kick per gun
	PiratePip = {
		time = 1.35,
		keys = {
			key(0.1, "out", { y = 0.5, pitch = 0.2, arm = 0.7, yaw = -0.3 }),
			key(0.15, "snap", { y = 0, z = -1, pitch = -0.25, arm = -0.1, yaw = 0 }),
			key(0.2, "out", { pitch = 0.16, arm = 0.45, z = -0.2 }),
			key(0.27, "smooth", { pitch = -0.12, arm = 0 }),
			key(0.32, "out", { pitch = 0.2, arm = 0.5, z = 0.6 }),
			key(0.39, "smooth", { pitch = -0.1, arm = 0 }),
			key(0.44, "out", { pitch = 0.24, arm = 0.55, z = 1.4 }),
			key(0.51, "smooth", { pitch = -0.06, arm = 0 }),
			key(0.56, "out", { pitch = 0.3, arm = 0.6, z = 2.2 }),
			key(0.63, "smooth", { pitch = -0.02, arm = 0 }),
			key(0.7, "out", { pitch = 0.55, arm = 1, z = 3.6 }),
			key(1, "smooth", { pitch = 0.1, arm = 0.1, z = 3 }),
		},
		arcs = {},
	},
	-- the eye of the storm
	WizardWisp = {
		time = 1.9,
		orbit = true,
		keys = {
			key(0.28, "out", { y = 6, pitch = 0.36, armY = 3, arm = 0.2 }),
			key(1.3, "line", { y = 5.4, pitch = 0.3, armY = 3, yaw = -TURN * 1.5 }),
			key(1.45, "snap", { yaw = -TURN * 2, pitch = -0.4, arm = -1.5, armY = 0.4 }),
			key(1.6, "line", { y = 4.6, pitch = -0.36, arm = -1.4 }),
		},
		arcs = {
			{ at = 0.02, time = 0.22, roll = 0.12, from = -2.8, to = 2.6, size = 1.1, y = 0.7 },
			{ at = 1.34, time = 0.12, roll = 1.5, from = 2.2, to = -0.5, size = 1, y = 1 },
		},
	},
	-- climbs, turns once around and burns everything below
	DragonPupDodo = {
		time = 1.7,
		keys = {
			key(0.06, "out", { y = -0.2, tall = -0.12, wings = 1.3 }),
			key(0.2, "snap", { y = 6.5, tall = 0.08, wings = -0.8, pitch = 0.1 }),
			key(0.36, "out", { wings = 1 }),
			key(0.52, "snap", { wings = -0.6 }),
			key(0.68, "out", { wings = 1 }),
			key(0.84, "snap", { wings = -0.6 }),
			key(0.9, "line", { yaw = -5.2 * 0.9 / 0.85, y = 6, pitch = -0.35, tall = 0 }),
			key(1.05, "out", { yaw = -TURN, wings = 1.3 }),
			key(1.2, "snap", { y = 0, pitch = -0.3, tall = -0.18, wings = 0.6 }),
			key(1.32, "line", { pitch = -0.26, tall = -0.16, wings = 0.6 }),
		},
		arcs = {},
		touch = 1.2,
	},
}

---------------------------------------------------------------------------
-- STRIKE of a hero that a player became: three steps, all landing 0.12 seconds after the button
---------------------------------------------------------------------------

local STRIKE = 0.12
HeroMoves.STRIKE = STRIKE

local function lunge(move, reach, time)
	move.ghosts, move.time = { STRIKE * 0.3, STRIKE + 0.04 }, time or 0.6
	for _, one in move.keys do
		if one.pose.z and one.pose.z < 0 then
			one.pose.z = -reach
		end
	end
	for _, arc in move.arcs do
		arc.size = 1.05
	end
	return move
end

local function finisher(high, turns)
	local move = lunge(leap(STRIKE, 1, high, 3.4, turns), 3.4, 1)
	-- one swing of the weapon around the hand before he looks up again
	table.insert(move.keys, key(0.4, "line", { armRoll = 0 }))
	table.insert(move.keys, key(0.5, "out", { y = 0.6, pitch = 0.1, arm = 0, armY = 1, armZ = -0.6 }))
	table.insert(move.keys, key(0.78, "smooth", { armRoll = -TURN, armY = 1 }))
	table.insert(move.keys, key(0.86, "snap", { y = 0, armY = -0.2, pitch = -0.12 }))
	return move
end

local function blades(high)
	return {
		lunge(sweep(STRIKE, 0.6, 1, 2.6), 2.6),
		lunge(whirl(STRIKE, 0.6, -1, 2.6), 2.6),
		finisher(high, 1),
	}
end

-- the gun does the talking: a swing of the barrel, a shot that spins him, a blast that throws him over
local gunner = {
	{
		time = 0.6,
		keys = {
			key(0.06, "out", { yaw = -0.9, pitch = 0.1, z = 0.4, arm = -0.3 }),
			key(0.12, "snap", { yaw = 0.8, pitch = -0.3, z = -2.4, arm = 0.15 }),
			key(0.18, "line", { yaw = 0.85 }),
			key(0.28, "out", { yaw = 1, z = -2 }),
		},
		arcs = { { at = 0.06, time = 0.07, roll = 0.2, from = 2.2, to = -1.4, size = 0.85 } },
		ghosts = { 0.03, 0.14 },
	},
	{
		time = 0.65,
		keys = {
			key(0.12, "out", { pitch = -0.3, z = -1.4, y = -0.1, arm = -0.2 }),
			key(0.18, "out", { pitch = 0.5, arm = 1, y = 1.2 }),
			key(0.36, "snap", { y = 0 }),
			key(0.42, "out", { yaw = -TURN, z = 1.6, pitch = 0, arm = 0.2 }),
		},
		arcs = {
			{ at = 0.13, time = 0.12, roll = -0.1, from = -0.4, to = 2.7, size = 0.8 },
			{ at = 0.24, time = 0.12, roll = -0.1, from = -2.8, to = -0.1, size = 0.8 },
		},
		touch = 0.36,
	},
	{
		time = 1,
		big = true,
		keys = {
			key(0.05, "out", { y = 1.2, pitch = 0.2, flip = 0 }),
			key(0.12, "snap", { y = 0.4, pitch = -0.6, arm = -0.6, z = -2, flip = 0 }),
			key(0.2, "line", { flip = 0, y = 0.6 }),
			key(0.4, "out", { y = 5, pitch = 0, arm = 0.4 }),
			key(0.64, "snap", { y = 0, pitch = -0.4, tall = -0.16 }),
			key(0.64, "line", { flip = TURN, z = 1.6 }),
			key(0.74, "line", { pitch = -0.38, tall = -0.14 }),
		},
		arcs = {},
		ghosts = { 0.2, 0.6 },
		touch = 0.64,
	},
}

-- claws, tail, and the full weight of a dragon
local beast = {
	{
		time = 0.6,
		keys = {
			key(0.05, "out", { yaw = -0.7, pitch = 0.3, roll = 0.2, y = 0.8, wings = 1 }),
			key(0.12, "snap", { yaw = 0.6, pitch = -0.35, roll = -0.15, y = 0, z = -3, wings = -0.3 }),
			key(0.18, "line", { yaw = 0.65 }),
		},
		arcs = {
			{ at = 0.05, time = 0.07, roll = 0.5, from = 1.7, to = -1.3, size = 0.9 },
			{ at = 0.065, time = 0.07, roll = 0.5, from = 1.7, to = -1.3, size = 0.72 },
		},
		ghosts = { 0.03, 0.14 },
	},
	{
		time = 0.7,
		keys = {
			key(0.04, "out", { yaw = 0.5, wings = 0.8 }),
			key(0.12, "line", { yaw = -pi, z = -2, pitch = -0.1, y = 0.5 }),
			key(0.32, "out", { yaw = -TURN, y = 0, z = -1.4, wings = 0.2 }),
		},
		arcs = {
			{ at = 0.03, time = 0.09, roll = -0.08, from = -2.8, to = 0.3, size = 1.15, y = 0.25 },
			{ at = 0.11, time = 0.12, roll = -0.08, from = -0.1, to = 2.9, size = 1.15, y = 0.25 },
		},
	},
	{
		time = 1.05,
		big = true,
		keys = {
			key(0.06, "out", { y = 4.5, pitch = 0.4, wings = 1.3, tall = 0.1 }),
			key(0.12, "snap", { y = 0, z = -3, pitch = -0.35, wings = -0.5, tall = -0.22 }),
			key(0.26, "line", { pitch = -0.32, tall = -0.2, wings = -0.5 }),
			-- throws the head back and roars
			key(0.46, "back", { pitch = 0.42, y = 0.4, z = -1.6, wings = 1.2, tall = 0.05 }),
			key(0.8, "line", { pitch = 0.36, wings = 1.05 }),
		},
		arcs = {},
		ghosts = { 0.02, 0.12 },
		touch = 0.12,
	},
}

HeroMoves.strikes = {
	BakerBram = blades(4.5),
	FisherFinn = blades(5),
	BeeKeeperBea = blades(4.5),
	BlacksmithBerta = blades(5),
	GardenerGwen = blades(4.5),
	PiratePip = gunner,
	WizardWisp = blades(5),
	DragonPupDodo = beast,
}

---------------------------------------------------------------------------
-- moments
---------------------------------------------------------------------------

HeroMoves.LANDS = { place = 0.36, upgrade = 0.5, evolve = 1.12, possess = 0.3 }

-- One knee and a fist on the ground, for as long as it takes to be impressive.
local function landing(at, stay, deep)
	local down = key(at, "snap", {
		x = 0,
		y = -0.1,
		z = 0,
		pitch = -0.5,
		arm = -1.2,
		armYaw = -0.9,
		armY = -0.4,
		tall = -0.26 * deep,
		wings = 1.2,
	})
	return down,
		key(at + 0.08, "out", { tall = -0.2 * deep }),
		key(
			at + stay,
			"line",
			{ y = -0.1, pitch = -0.46, arm = -1.15, armYaw = -0.9, tall = -0.2 * deep, wings = 1.1 }
		),
		key(at + stay + 0.22, "back", { y = 0, pitch = 0.1, arm = 0.1, armYaw = 0, armY = 0.5, tall = 0.05 })
end

HeroMoves.moments = {
	-- falls out of the sky at an angle
	place = {
		time = 1.02,
		cut = true,
		keys = {
			key(0, "line", { x = 12, y = 52, z = 16, pitch = -0.9, arm = -1.2, tall = 0.25, wings = -0.6 }),
			landing(0.36, 0.26, 1),
		},
		arcs = {},
	},
	-- winds itself up out of the ground and lands heavier than it left
	upgrade = {
		time = 1.05,
		cut = true,
		keys = {
			key(0.09, "out", { y = -0.2, pitch = -0.25, tall = -0.2, wings = 1.2 }),
			key(0.32, "out", { y = 4.4, pitch = 0.3, arm = 0.2, armY = 2, tall = 0.12, wings = -0.4 }),
			key(0.38, "line", { yaw = TURN, y = 4.4 }),
			landing(0.5, 0.16, 0.7),
		},
		arcs = {
			{ at = 0.1, time = 0.14, roll = 0.15, from = 2.8, to = -2.4, y = 0.4 },
			{ at = 0.24, time = 0.14, roll = -0.15, from = 2.4, to = -2.8, y = 0.7 },
		},
	},
	-- lifted by its own power, held there, thrown down as a champion
	evolve = {
		time = 2.05,
		cut = true,
		keys = {
			key(0, "line", { grow = -0.38 }),
			key(0.12, "out", { y = -0.2, pitch = -0.4, tall = -0.16 }),
			key(0.7, "smooth", { y = 9, pitch = 0.34, armY = 2.2, wings = 1.3, grow = -0.2 }),
			key(0.95, "back", { grow = 0.16, tall = 0.05, armY = 2.6, pitch = 0.4 }),
			key(0.98, "smooth", { yaw = TURN * 3, y = 9.6 }),
			key(1.12, "snap", { grow = 0.12 }),
			landing(1.12, 0.32, 1),
		},
		arcs = {
			{ at = 0.55, time = 0.16, roll = 0.12, from = 2.8, to = -2.4, size = 1.1, y = 0.8 },
			{ at = 0.72, time = 0.14, roll = -0.12, from = 2.4, to = -2.8, size = 1.2, y = 1 },
			{ at = 0.84, time = 0.12, roll = 0.12, from = 2.8, to = -2.4, size = 1.3, y = 1.1 },
		},
	},
	-- the player wakes up inside the hero
	possess = {
		time = 0.72,
		cut = true,
		keys = {
			key(0, "line", { pitch = -0.5, tall = -0.2, arm = -0.9, y = -0.1 }),
			key(0.16, "back", { y = 2.2, pitch = 0.35, arm = 0.3, armY = 1.8, tall = 0.12, wings = 1.3 }),
			key(0.3, "snap", { y = 0, pitch = -0.2, tall = -0.1, armY = 0 }),
			key(0.38, "line", { tall = -0.08 }),
		},
		arcs = { { at = 0.04, time = 0.16, roll = 0.2, from = 2.6, to = -2.2, size = 0.9 } },
	},
	-- stands down again
	release = {
		time = 0.45,
		keys = {
			key(0.12, "out", { y = -0.1, pitch = -0.25, tall = -0.08 }),
			key(0.3, "back", { pitch = 0.04 }),
		},
		arcs = {},
	},
	victory = {
		time = 1.1,
		keys = {
			key(0.12, "out", { y = -0.2, tall = -0.16, pitch = -0.2 }),
			key(0.4, "out", { y = 6, tall = 0.1, armY = 2, pitch = 0.2, wings = 1.2 }),
			key(0.5, "line", { yaw = TURN }),
			key(0.64, "snap", { y = 0, tall = -0.18, pitch = -0.4, armY = 0, wings = 0 }),
			key(0.74, "line", { tall = -0.16, pitch = -0.38 }),
		},
		arcs = {
			{ at = 0.18, time = 0.16, roll = 0.15, from = 2.8, to = -2.4, y = 0.6 },
			{ at = 0.34, time = 0.16, roll = -0.15, from = 2.4, to = -2.8, y = 0.7 },
		},
		touch = 0.64,
	},
}

---------------------------------------------------------------------------
-- flourishes: a cleared wave, or a hero with nothing to do
---------------------------------------------------------------------------

-- Spins the weapon in the hand like a propeller and plants it.
local function twirl(turns)
	return {
		time = 1.25,
		keys = {
			key(0.16, "out", { y = 0.2, pitch = 0.1, armY = 1.2, armZ = -0.9 }),
			key(0.16, "line", { armRoll = 0 }),
			key(0.78, "smooth", { armRoll = -TURN * turns, armY = 1.4, armZ = -0.9 }),
			key(0.92, "snap", { y = -0.05, pitch = -0.2, armY = -0.5, armZ = -0.3 }),
			key(1.02, "line", { pitch = -0.18, armY = -0.5, armZ = -0.3 }),
		},
		arcs = {
			{ at = 0.2, time = 0.26, roll = 0, from = 2.8, to = -2.6, front = true, size = 0.55 },
			{ at = 0.42, time = 0.26, roll = 0, from = 2.8, to = -2.6, front = true, size = 0.55 },
		},
		touch = 0.92,
	}
end

HeroMoves.flourishes = {
	BakerBram = twirl(1),
	FisherFinn = twirl(2),
	BeeKeeperBea = twirl(2),
	-- throws the hammer up and catches it
	BlacksmithBerta = {
		time = 1.4,
		keys = {
			key(0.16, "out", { y = -0.15, pitch = -0.2, armY = -0.8 }),
			key(0.24, "line", { arm = 0 }),
			key(0.32, "snap", { y = 0.4, pitch = 0.3 }),
			key(0.66, "out", { armY = 8.5 }),
			key(0.9, "smooth", { pitch = 0.26, y = 0 }),
			key(1.04, "snap", { armY = -0.3 }),
			key(1.04, "line", { arm = -TURN * 2 }),
			key(1.1, "out", { y = -0.2, pitch = -0.2, armY = -0.5 }),
		},
		arcs = {},
		touch = 1.04,
	},
	GardenerGwen = twirl(1),
	-- gun up, over the shoulder, and level again
	PiratePip = {
		time = 1.3,
		keys = {
			key(0.2, "out", { arm = 0.5, pitch = 0.16, armY = 0.4 }),
			key(0.75, "smooth", { arm = TURN, armY = 1.6, pitch = 0.12 }),
			key(0.95, "back", { arm = TURN + 0.9, pitch = 0.2, armY = 0.6 }),
			key(1.1, "line", { arm = TURN + 0.9, pitch = 0.2 }),
		},
		arcs = {},
	},
	WizardWisp = {
		time = 1.5,
		orbit = true,
		keys = {
			key(0.4, "out", { y = 2.6, pitch = 0.2, armY = 1.6 }),
			key(1.05, "smooth", { yaw = -TURN, armRoll = TURN, y = 2.4, armY = 1.6 }),
			key(1.3, "snap", { y = 0, armY = 0, pitch = -0.1 }),
		},
		arcs = { { at = 0.3, time = 0.3, roll = 0.1, from = -2.8, to = 2.4, y = 0.7 } },
	},
	-- rears up and roars
	DragonPupDodo = {
		time = 1.4,
		keys = {
			key(0.18, "out", { y = -0.1, pitch = -0.2, wings = 0.2, tall = -0.06 }),
			key(0.42, "back", { y = 0.7, pitch = 0.5, wings = 1.4, tall = 0.05 }),
			key(0.6, "line", { roll = 0.05 }),
			key(0.7, "line", { roll = -0.05 }),
			key(0.8, "line", { roll = 0.05 }),
			key(1, "line", { pitch = 0.44, wings = 1.2, y = 0.6 }),
		},
		arcs = {},
	},
}

return HeroMoves
