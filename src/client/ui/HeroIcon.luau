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

-- props are Frame properties (Size, Position, Parent, ...). form is 1..4.
function HeroIcon.create(props, heroId, form, skinId): Frame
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
	local frame = Kit.make("Frame", p, {
		Kit.corner(5),
		Kit.rim(2, color),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Kit.colors.ink:Lerp(color, 0.12)),
				ColorSequenceKeypoint.new(0.55, Kit.colors.ink:Lerp(color, 0.3)),
				ColorSequenceKeypoint.new(1, Kit.colors.ink:Lerp(color, 0.72)),
			}),
		}),
	})
	if not ModelView.hero({ Parent = frame }, heroId, form or 1, skinId, VIEW) then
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
