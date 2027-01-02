-- A big attack that comes down outside the picture is no fun: the camera calmly turns until you see it land.
-- It turns no further than needed and never while the player already has it in view.
local Comfort = require(script.Parent.Comfort)

local Glance = {}

local WIDE = math.rad(24) -- this far from the middle is still well in view
local TIME = 0.4
local NEAR = 5 -- studs: on top of yourself is always in view

local goal: Vector3?
local began, total, done = 0, 0, 0
local before = Vector3.zero

function Glance.at(spot: Vector3)
	if Comfort.shake() then
		goal, began = spot, 0
	end
end

-- After the player camera, every frame. `focus` is what the camera circles around.
function Glance.step(camera: Camera, focus: Vector3)
	if not goal then
		return
	end
	if began == 0 then
		local way = (goal - focus) * Vector3.new(1, 0, 1)
		local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if way.Magnitude < NEAR or look.Magnitude < 0.01 then
			goal = nil
			return
		end
		local angle = look:Angle(way, Vector3.yAxis)
		total = math.sign(angle) * (math.abs(angle) - WIDE)
		if math.abs(angle) <= WIDE then
			goal = nil
			return
		end
		began, done, before = os.clock(), 0, focus
		-- the player camera only takes over an angle that was set while it was Scriptable
		camera.CameraType = Enum.CameraType.Scriptable
	end
	-- meanwhile nobody else lets the camera walk along
	camera.CFrame += focus - before
	before = focus
	local a = math.min((os.clock() - began) / TIME, 1)
	local eased = total * a * a * (3 - 2 * a)
	camera.CFrame = CFrame.new(focus) * CFrame.Angles(0, eased - done, 0) * CFrame.new(-focus) * camera.CFrame
	done = eased
	if a >= 1 then
		goal = nil
		camera.CameraType = Enum.CameraType.Custom
	end
end

-- Leaving the fight halfway a turn.
function Glance.stop()
	goal = nil
end

return Glance
