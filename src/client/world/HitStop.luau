-- The tiny stop when your own blow lands: the swing of your hero holds still for a few hundredths of a second.
-- Only the arms and upper body of your own avatar, never its legs, the camera or anybody else. The monsters you
-- hit hold their recoil, see MonsterView.hit.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Comfort = require(script.Parent.Comfort)

local HitStop = {}

HitStop.LIGHT, HitStop.HEAVY = 0.04, 0.07
local SWING_TIME = 0.5 -- seconds after a swing started in which there is something to hold
-- the joints a swing moves, see AvatarPose
local JOINTS = {
	Waist = true,
	Neck = true,
	RightShoulder = true,
	["Right Shoulder"] = true,
	RightElbow = true,
	RightWrist = true,
	LeftShoulder = true,
	["Left Shoulder"] = true,
	LeftElbow = true,
	LeftWrist = true,
}

local swungAt = -10
local holdUntil = 0
local pose = nil -- { [joint] = Transform } of the moment of the hit
local watching: RBXScriptConnection? = nil

-- Your own hero started a swing.
function HitStop.swung()
	swungAt = os.clock()
end

-- Seconds to stop for a hit, 0 when the player switched it off.
function HitStop.length(heavy: boolean): number
	if not Comfort.hitstop() then
		return 0
	end
	return if heavy then HitStop.HEAVY else HitStop.LIGHT
end

local function hold()
	if os.clock() >= holdUntil then
		return
	end
	if not pose then
		pose = {}
		local character = Players.LocalPlayer.Character
		for _, item in if character then character:GetDescendants() else {} do
			if (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) and JOINTS[item.Name] then
				pose[item] = (item :: any).Transform
			end
		end
		return
	end
	for joint, transform in pose do
		(joint :: any).Transform = transform
	end
end

local function step()
	if os.clock() >= holdUntil then
		pose = nil
		if watching then
			watching:Disconnect()
			watching = nil
		end
		return
	end
	-- deferred, so that it comes after the animations and the swing of this frame
	task.defer(hold)
end

-- Holds the swing of your own hero for `seconds`, from this frame on.
function HitStop.body(seconds: number)
	if seconds <= 0 or os.clock() - swungAt > SWING_TIME then
		return
	end
	holdUntil = os.clock() + seconds
	pose = nil
	if not watching then
		watching = RunService.PreSimulation:Connect(step)
	end
end

return HitStop
