-- A very short brightening of the whole picture for the biggest moments. Rare on purpose, and off with reduced motion.
local Lighting = game:GetService("Lighting")
local Effects = require(script.Parent.Effects)

local ScreenFlash = {}

local MIN_GAP = 0.8 -- never flickers, also not when five specials land together
local last = -10
local grade: ColorCorrectionEffect

function ScreenFlash.show(color: Color3, strength: number?, seconds: number?)
	local now = os.clock()
	if now - last < MIN_GAP or Effects.reducedMotion() then
		return
	end
	last = now
	if not grade or not grade.Parent then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "HitFlash"
		grade.Parent = Lighting
	end
	local power = strength or 0.5
	grade.Enabled = true
	Effects.animate(seconds or 0.25, function(a)
		local left = (1 - a) ^ 2 * power
		grade.Brightness = 0.28 * left
		grade.Contrast = 0.35 * left
		grade.TintColor = Color3.new(1, 1, 1):Lerp(color, left)
		if a >= 1 then
			grade.Enabled = false
		end
		return true
	end)
end

return ScreenFlash
