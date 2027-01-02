-- Card art for a hero: a dark niche lit in the colour of its rarity, with the 3D model in it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)

local HeroIcon = {}

local VIEW = { yaw = 26, pitch = 12, zoom = 1.2, rise = -0.05 }

local function initials(heroId)
	local def = Heroes.get(heroId)
	local text = ""
	for word in string.gmatch(def and def.name or "?", "%S+") do
		text ..= string.sub(word, 1, 1)
	end
	return text
end

function HeroIcon.color(heroId): Color3
	local def = Heroes.get(heroId)
	local rarity = def and Rarities.defs[def.rarity]
	return rarity and rarity.color or Kit.colors.gray
end

-- props are Frame properties (Size, Position, Parent, ...). form is 1..4. `look` is for the small buttons of the
-- battle screen: `view` frames the model closer, `bright` lights it so it still reads on a phone.
function HeroIcon.create(
	props,
	heroId,
	form,
	skinId,
	look: { view: ModelView.View?, bright: boolean? }?
): Frame
	local color = HeroIcon.color(heroId)
	local p = {
		BackgroundColor3 = Kit.colors.white,
		Size = UDim2.fromOffset(96, 96),
		ClipsDescendants = true,
	}
	local parent
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			p[key] = value
		end
	end
	local bright = look ~= nil and look.bright == true
	local low, middle, high = 0.12, 0.3, 0.72
	if bright then
		low, middle, high = 0.3, 0.55, 0.9
	end
	local frame = Kit.make("Frame", p, {
		Kit.corner(5),
		Kit.rim(2, color),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Kit.colors.ink:Lerp(color, low)),
				ColorSequenceKeypoint.new(0.55, Kit.colors.ink:Lerp(color, middle)),
				ColorSequenceKeypoint.new(1, Kit.colors.ink:Lerp(color, high)),
			}),
		}),
	})
	local view = look and look.view or VIEW
	local viewport = ModelView.hero({ Parent = frame }, heroId, form or 1, skinId, view)
	if viewport and bright then
		viewport.Ambient = Color3.fromRGB(215, 210, 220)
		viewport.LightColor = Color3.fromRGB(255, 246, 230)
	end
	if not viewport then
		Kit.label({
			Text = initials(heroId),
			FontFace = Kit.fontBold,
			TextScaled = true,
			Size = UDim2.fromScale(0.8, 0.6),
			Position = UDim2.fromScale(0.1, 0.2),
			Parent = frame,
		})
	end
	frame.Parent = parent
	return frame
end

return HeroIcon
