-- Camera shake: every hit adds an amount that dies out. CameraRig and Possess multiply Shake.offset() into the camera.
local Effects = require(script.Parent.Effects)

local Shake = {}

local MAX = 1.4
local PACE = 22

local shakes = {}

-- strength 0.1 is a footstep, 1 is a meteor. `position` makes something far from the camera's focus count less.
function Shake.add(strength: number, seconds: number?)
	if Effects.reducedMotion() or strength <= 0.01 then
		return
	end
	-- many small ones at once would only pile up
	if #shakes >= 8 then
		table.remove(shakes, 1)
	end
	table.insert(
		shakes,
		{ strength = strength, start = os.clock(), time = seconds or 0.25 + strength * 0.35 }
	)
end

local function level()
	local now, sum = os.clock(), 0
	for i = #shakes, 1, -1 do
		local shake = shakes[i]
		local a = (now - shake.start) / shake.time
		if a >= 1 then
			table.remove(shakes, i)
		else
			sum = math.max(sum, shake.strength * (1 - a) ^ 2) + sum * 0.15
		end
	end
	return math.min(sum, MAX)
end

-- distance = how far the camera is from what it looks at, so the shake looks the same close by and from above.
function Shake.offset(distance: number?): CFrame
	if #shakes == 0 then
		return CFrame.identity
	end
	local power = level()
	if power <= 0 then
		return CFrame.identity
	end
	local t = os.clock() * PACE
	local reach = (distance or 25) * 0.011 * power
	return CFrame.new(math.noise(t, 1) * 2 * reach, math.noise(t, 7) * 2 * reach, 0)
		* CFrame.Angles(0, 0, math.noise(t, 13) * 0.022 * power)
end

return Shake
