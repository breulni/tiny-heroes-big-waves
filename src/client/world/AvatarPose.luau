-- The swings of a hero, drawn on the avatar itself. Only arms and upper body: the legs keep running underneath.
-- (The sword animations that ship with Roblox also lock the legs, which looked like flying.)
-- The pose is laid over the normal animation every frame, so it works for every avatar and without uploaded animations.
local RunService = game:GetService("RunService")

local AvatarPose = {}

local ANG = CFrame.Angles
local rad = math.rad
local AIM_MOST = rad(70) -- how far the upper body turns towards a monster while the legs run another way

-- Joint names of the two kinds of avatar.
local JOINTS = {
	waist = { "Waist" },
	neck = { "Neck" },
	rightArm = { "RightShoulder", "Right Shoulder" },
	rightElbow = { "RightElbow" },
	rightWrist = { "RightWrist" },
	leftArm = { "LeftShoulder", "Left Shoulder" },
	leftElbow = { "LeftElbow" },
	leftWrist = { "LeftWrist" },
}

-- An arm that points somewhere: side = degrees to the left of forward, up = 90 for straight ahead, 180 for up.
local function arm(side: number, up: number): CFrame
	return ANG(0, rad(side), 0) * ANG(rad(up), 0, 0)
end
local function bend(degrees: number): CFrame
	return ANG(rad(degrees), 0, 0)
end
-- Upper body: turned to the left, and leaning back (or forward when negative).
local function body(left: number, back: number): CFrame
	return ANG(0, rad(left), 0) * ANG(rad(back), 0, 0)
end

-- clip = list of { moment 0..1, joints }. Between two moments the joints glide, faster towards the blow.
local CLIPS = {
	slashLeft = {
		time = 0.42,
		frames = {
			{
				0,
				{
					waist = body(-38, 0),
					rightArm = arm(-75, 105),
					rightElbow = bend(25),
					leftArm = arm(20, 35),
				},
			},
			{
				0.4,
				{
					waist = body(38, -8),
					rightArm = arm(70, 80),
					rightElbow = bend(5),
					leftArm = arm(20, -25),
				},
			},
			{
				1,
				{ waist = body(25, -4), rightArm = arm(50, 60), rightElbow = bend(20), leftArm = arm(10, 0) },
			},
		},
	},
	slashRight = {
		time = 0.42,
		frames = {
			{
				0,
				{
					waist = body(40, 0),
					rightArm = arm(75, 100),
					rightElbow = bend(40),
					leftArm = arm(10, -10),
				},
			},
			{
				0.4,
				{
					waist = body(-35, -8),
					rightArm = arm(-70, 85),
					rightElbow = bend(5),
					leftArm = arm(20, 45),
				},
			},
			{
				1,
				{
					waist = body(-20, -4),
					rightArm = arm(-45, 65),
					rightElbow = bend(20),
					leftArm = arm(10, 20),
				},
			},
		},
	},
	chop = {
		time = 0.55,
		frames = {
			{
				0,
				{
					waist = body(-10, 18),
					rightArm = arm(5, 195),
					rightElbow = bend(35),
					leftArm = arm(-15, 180),
				},
			},
			{
				0.35,
				{
					waist = body(5, -34),
					rightArm = arm(12, 48),
					rightElbow = bend(0),
					leftArm = arm(-18, 50),
				},
			},
			{
				1,
				{ waist = body(0, -14), rightArm = arm(8, 35), rightElbow = bend(15), leftArm = arm(-8, 25) },
			},
		},
	},
	-- low, from the right hip up to the left shoulder
	uppercut = {
		time = 0.42,
		frames = {
			{
				0,
				{
					waist = body(-45, -14),
					rightArm = arm(-50, 20),
					rightElbow = bend(20),
					leftArm = arm(25, 40),
				},
			},
			{
				0.4,
				{
					waist = body(35, 14),
					rightArm = arm(35, 170),
					rightElbow = bend(10),
					leftArm = arm(20, -20),
				},
			},
			{
				1,
				{ waist = body(18, 4), rightArm = arm(25, 120), rightElbow = bend(30), leftArm = arm(10, 0) },
			},
		},
	},
	-- both hands, all the way round
	sweep = {
		time = 0.5,
		frames = {
			{
				0,
				{
					waist = body(-62, 4),
					rightArm = arm(-60, 95),
					rightElbow = bend(30),
					leftArm = arm(-70, 95),
				},
			},
			{
				0.45,
				{
					waist = body(66, -12),
					rightArm = arm(62, 82),
					rightElbow = bend(0),
					leftArm = arm(40, 80),
				},
			},
			{
				1,
				{
					waist = body(40, -6),
					rightArm = arm(48, 60),
					rightElbow = bend(20),
					leftArm = arm(25, 40),
				},
			},
		},
	},
	-- one arm straight down on a head
	slam = {
		time = 0.44,
		frames = {
			{
				0,
				{
					waist = body(-28, 14),
					rightArm = arm(-18, 190),
					rightElbow = bend(50),
					leftArm = arm(20, 60),
				},
			},
			{
				0.38,
				{
					waist = body(24, -26),
					rightArm = arm(18, 55),
					rightElbow = bend(0),
					leftArm = arm(20, -30),
				},
			},
			{
				1,
				{
					waist = body(12, -10),
					rightArm = arm(10, 45),
					rightElbow = bend(15),
					leftArm = arm(10, 0),
				},
			},
		},
	},
	thrust = {
		time = 0.4,
		frames = {
			{
				0,
				{
					waist = body(-50, 4),
					rightArm = arm(-40, 60),
					rightElbow = bend(95),
					leftArm = arm(30, 80),
				},
			},
			{
				0.35,
				{
					waist = body(38, -14),
					rightArm = arm(38, 92),
					rightElbow = bend(0),
					leftArm = arm(35, -30),
				},
			},
			{
				1,
				{
					waist = body(15, -4),
					rightArm = arm(20, 70),
					rightElbow = bend(35),
					leftArm = arm(10, 10),
				},
			},
		},
	},
	-- from the hip, without drawing far
	snapshot = {
		time = 0.34,
		frames = {
			{
				0,
				{
					waist = body(-30, -8),
					leftArm = arm(30, 70),
					leftWrist = bend(-60),
					rightArm = arm(45, 65),
					rightElbow = bend(80),
				},
			},
			{
				0.35,
				{
					waist = body(-42, -4),
					leftArm = arm(42, 84),
					leftWrist = bend(-74),
					rightArm = arm(-40, 60),
					rightElbow = bend(80),
				},
			},
			{
				1,
				{
					waist = body(-25, -2),
					leftArm = arm(30, 60),
					leftWrist = bend(-55),
					rightArm = arm(5, 35),
					rightElbow = bend(50),
				},
			},
		},
	},
	-- leaning far back for a heavy bow
	fullDraw = {
		time = 0.5,
		frames = {
			{
				0,
				{
					waist = body(-52, 6),
					leftArm = arm(52, 98),
					leftWrist = bend(-82),
					rightArm = arm(70, 92),
					rightElbow = bend(95),
				},
			},
			{
				0.34,
				{
					waist = body(-66, 14),
					leftArm = arm(64, 104),
					leftWrist = bend(-82),
					rightArm = arm(-40, 92),
					rightElbow = bend(140),
				},
			},
			{
				0.46,
				{
					waist = body(-50, -10),
					leftArm = arm(50, 88),
					leftWrist = bend(-82),
					rightArm = arm(-75, 70),
					rightElbow = bend(30),
				},
			},
			{
				1,
				{
					waist = body(-35, 0),
					leftArm = arm(40, 75),
					leftWrist = bend(-70),
					rightArm = arm(10, 40),
					rightElbow = bend(60),
				},
			},
		},
	},
	quake = {
		time = 0.85,
		frames = {
			{
				0,
				{
					waist = body(0, 24),
					rightArm = arm(8, 205),
					rightElbow = bend(30),
					leftArm = arm(-8, 205),
				},
			},
			{
				0.3,
				{
					waist = body(0, -48),
					rightArm = arm(14, 55),
					rightElbow = bend(0),
					leftArm = arm(-14, 55),
				},
			},
			{
				0.75,
				{
					waist = body(0, -44),
					rightArm = arm(14, 50),
					rightElbow = bend(0),
					leftArm = arm(-14, 50),
				},
			},
			{
				1,
				{ waist = body(0, -10), rightArm = arm(5, 20), rightElbow = bend(10), leftArm = arm(-5, 20) },
			},
		},
	},
	-- The bow is in the left hand: that side turns to the front and the right hand draws the string.
	shoot = {
		time = 0.42,
		frames = {
			{
				0,
				{
					waist = body(-48, 0),
					leftArm = arm(48, 92),
					leftWrist = bend(-82),
					rightArm = arm(75, 88),
					rightElbow = bend(95),
				},
			},
			{
				0.3,
				{
					waist = body(-55, 4),
					leftArm = arm(55, 94),
					leftWrist = bend(-82),
					rightArm = arm(-15, 88),
					rightElbow = bend(135),
				},
			},
			{
				0.42,
				{
					waist = body(-50, 6),
					leftArm = arm(50, 100),
					leftWrist = bend(-82),
					rightArm = arm(-45, 80),
					rightElbow = bend(70),
				},
			},
			{
				1,
				{
					waist = body(-42, 0),
					leftArm = arm(42, 80),
					leftWrist = bend(-75),
					rightArm = arm(10, 45),
					rightElbow = bend(70),
				},
			},
		},
	},
	volley = {
		time = 0.8,
		frames = {
			{
				0,
				{
					waist = body(-45, 12),
					leftArm = arm(45, 135),
					leftWrist = bend(-82),
					rightArm = arm(60, 125),
					rightElbow = bend(95),
				},
			},
			{
				0.4,
				{
					waist = body(-55, 20),
					leftArm = arm(55, 142),
					leftWrist = bend(-82),
					rightArm = arm(-20, 115),
					rightElbow = bend(130),
				},
			},
			{
				0.5,
				{
					waist = body(-48, 14),
					leftArm = arm(48, 146),
					leftWrist = bend(-82),
					rightArm = arm(-50, 95),
					rightElbow = bend(60),
				},
			},
			{
				1,
				{
					waist = body(-20, 4),
					leftArm = arm(30, 70),
					leftWrist = bend(-60),
					rightArm = arm(0, 30),
					rightElbow = bend(40),
				},
			},
		},
	},
	-- Staffs: the wrist keeps the head of the staff in front while the arm goes forward.
	cast = {
		time = 0.45,
		frames = {
			{
				0,
				{
					waist = body(-30, 8),
					rightArm = arm(-20, 60),
					rightElbow = bend(70),
					rightWrist = bend(-60),
					leftArm = arm(20, 40),
				},
			},
			{
				0.3,
				{
					waist = body(28, -12),
					rightArm = arm(-24, 88),
					rightElbow = bend(4),
					rightWrist = bend(-128),
					leftArm = arm(35, -25),
				},
			},
			{
				1,
				{
					waist = body(10, -4),
					rightArm = arm(-8, 50),
					rightElbow = bend(25),
					rightWrist = bend(-70),
					leftArm = arm(12, 5),
				},
			},
		},
	},
	castBack = {
		time = 0.45,
		frames = {
			{
				0,
				{
					waist = body(45, 4),
					rightArm = arm(50, 70),
					rightElbow = bend(50),
					rightWrist = bend(-80),
					leftArm = arm(30, 10),
				},
			},
			{
				0.3,
				{
					waist = body(-28, -6),
					rightArm = arm(24, 90),
					rightElbow = bend(2),
					rightWrist = bend(-128),
					leftArm = arm(20, 85),
				},
			},
			{
				1,
				{
					waist = body(-10, 0),
					rightArm = arm(8, 50),
					rightElbow = bend(25),
					rightWrist = bend(-70),
					leftArm = arm(10, 30),
				},
			},
		},
	},
	castBig = {
		time = 0.6,
		frames = {
			{
				0,
				{
					waist = body(0, 20),
					rightArm = arm(-10, 165),
					rightElbow = bend(30),
					rightWrist = bend(-150),
					leftArm = arm(15, 160),
				},
			},
			{
				0.4,
				{
					waist = body(0, -30),
					rightArm = arm(-4, 82),
					rightElbow = bend(0),
					rightWrist = bend(-120),
					leftArm = arm(8, 80),
				},
			},
			{
				1,
				{
					waist = body(0, -10),
					rightArm = arm(-4, 45),
					rightElbow = bend(20),
					rightWrist = bend(-60),
					leftArm = arm(6, 35),
				},
			},
		},
	},
	-- both hands to the sky, then down with it
	summon = {
		time = 0.95,
		frames = {
			{
				0,
				{
					waist = body(0, 10),
					rightArm = arm(-15, 120),
					rightElbow = bend(20),
					rightWrist = bend(-120),
					leftArm = arm(20, 110),
				},
			},
			{
				0.55,
				{
					waist = body(0, 24),
					rightArm = arm(-20, 172),
					rightElbow = bend(0),
					rightWrist = bend(-165),
					leftArm = arm(25, 170),
				},
			},
			{
				0.7,
				{
					waist = body(0, -28),
					rightArm = arm(-6, 80),
					rightElbow = bend(0),
					rightWrist = bend(-120),
					leftArm = arm(12, 75),
				},
			},
			{
				1,
				{
					waist = body(0, -12),
					rightArm = arm(-4, 45),
					rightElbow = bend(20),
					rightWrist = bend(-60),
					leftArm = arm(6, 30),
				},
			},
		},
	},
	-- Knocked out: bent over until the hero is on its feet again.
	beaten = {
		time = 0.3,
		stay = true,
		frames = {
			{ 0, { waist = body(0, -20), neck = bend(-15) } },
			{
				1,
				{
					waist = body(0, -62),
					neck = bend(-30),
					rightArm = arm(5, 62),
					leftArm = arm(-5, 62),
					rightElbow = bend(10),
					leftElbow = bend(10),
				},
			},
		},
	},
}

local BLEND_IN, BLEND_OUT = 0.06, 0.16

local playing = {} -- [character] = { clip, start, aim }
local rigs = setmetatable({}, { __mode = "k" }) -- [character] = { [our joint name] = Motor6D or AnimationConstraint }

local function rig(character: Model)
	local known = rigs[character]
	if known then
		return known
	end
	local byName = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			byName[item.Name] = item
		end
	end
	known = {}
	for name, options in JOINTS do
		for _, option in options do
			known[name] = known[name] or byName[option]
		end
	end
	if next(known) then
		rigs[character] = known
	end
	return known
end

local function ease(alpha: number): number
	return 1 - (1 - alpha) ^ 2.4
end

-- Joints of a clip at this moment (0..1).
local function poseAt(frames, at: number)
	local before, after = frames[1], frames[#frames]
	for index = 2, #frames do
		if at <= frames[index][1] then
			before, after = frames[index - 1], frames[index]
			break
		end
	end
	local span = math.max(after[1] - before[1], 0.001)
	local alpha = ease(math.clamp((at - before[1]) / span, 0, 1))
	local pose = {}
	for name, target in after[2] do
		pose[name] = (before[2][name] or CFrame.identity):Lerp(target, alpha)
	end
	return pose
end

-- Starts a move. aim() may return the point the upper body turns to while the legs go their own way.
function AvatarPose.play(character: Model, name: string, aim: (() -> Vector3?)?)
	playing[character] = { clip = CLIPS[name], start = os.clock(), aim = aim }
end

function AvatarPose.stop(character: Model)
	local move = playing[character]
	if move and move.clip.stay then
		playing[character] = nil
	end
end

local function turn(character: Model, aim: (() -> Vector3?)?): number
	local point = aim and aim()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not point or not root then
		return 0
	end
	local way = root.CFrame:PointToObjectSpace(point)
	local angle = math.atan2(-way.X, -way.Z)
	return math.clamp(angle, -AIM_MOST, AIM_MOST)
end

local function step()
	local now = os.clock()
	for character, move in playing do
		local clip = move.clip
		local age = now - move.start
		local ended = age > clip.time + BLEND_OUT and not clip.stay
		if ended or not character.Parent then
			playing[character] = nil
			continue
		end
		local weight = math.min(1, age / BLEND_IN)
		if age > clip.time and not clip.stay then
			weight = 1 - (age - clip.time) / BLEND_OUT
		end
		local pose = poseAt(clip.frames, math.min(1, age / clip.time))
		if pose.waist then
			pose.waist = ANG(0, turn(character, move.aim), 0) * pose.waist
		end
		local joints = rig(character)
		for name, target in pose do
			local joint = joints[name]
			if joint then
				joint.Transform = joint.Transform:Lerp(target, weight)
			end
		end
	end
end

-- After the normal animations of this frame, before the avatar is drawn.
RunService.PreSimulation:Connect(step)

return AvatarPose
