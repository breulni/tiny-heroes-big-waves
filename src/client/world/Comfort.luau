-- What the player switched off in the settings: shaking, flashing and the tiny stop on a hit.
-- Nothing set means on. Reduced motion in the Roblox settings turns all three off.
local Store = require(script.Parent.Parent.Store)
local Effects = require(script.Parent.Effects)

local Comfort = {}

local function wanted(key: string): boolean
	local profile = Store.get("profile")
	local settings = profile and profile.settings
	return not (settings and settings[key] == false) and not Effects.reducedMotion()
end

function Comfort.shake(): boolean
	return wanted("shake")
end

function Comfort.flash(): boolean
	return wanted("flash")
end

function Comfort.hitstop(): boolean
	return wanted("hitstop")
end

return Comfort
