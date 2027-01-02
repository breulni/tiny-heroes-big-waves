-- The bar over a monster; bosses get a bigger one with their name.
local Kit = require(script.Parent.Parent.ui.Kit)
local Detail = require(script.Parent.Detail)

local HealthBar = {}

local BLOOD, WOUNDED = Color3.fromRGB(214, 48, 48), Color3.fromRGB(255, 120, 40)
local SHIELD = Color3.fromRGB(120, 215, 255)
local NEAR = 42 -- studs from the camera: an old phone only draws the bars of the monsters around you, each is four draws

function HealthBar.create(model: Model, height: number, def): (BillboardGui, Frame)
	local boss = def.boss
	local gui = Kit.make("BillboardGui", {
		Name = "Health",
		Size = if boss == "final"
			then UDim2.fromScale(15, 3.4)
			elseif boss then UDim2.fromScale(11, 2.8)
			else UDim2.fromScale(3.4, 0.46),
		StudsOffsetWorldSpace = Vector3.new(0, height + (if boss then 2.4 else 1), 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = boss ~= nil,
		Adornee = model.PrimaryPart,
	})
	if not boss and Detail.isLean() then
		gui.MaxDistance = NEAR
	end
	local back = Kit.make("Frame", {
		Name = "Back",
		Position = UDim2.fromScale(0, if boss then 0.66 else 0),
		Size = UDim2.fromScale(1, if boss then 0.34 else 1),
		BackgroundColor3 = Kit.colors.ink,
		Parent = gui,
	})
	if boss then
		Kit.stroke(Kit.colors.edge, 2).Parent = back
		Kit.make("TextLabel", {
			Name = "Title",
			Size = UDim2.fromScale(1, 0.62),
			BackgroundTransparency = 1,
			FontFace = Kit.fontTitle,
			TextScaled = true,
			Text = def.name,
			TextColor3 = if boss == "final" then Kit.colors.gold else Kit.colors.text,
			TextStrokeTransparency = 0,
			TextStrokeColor3 = Kit.colors.ink,
			Parent = gui,
		})
	end
	local fill = Kit.make("Frame", {
		Name = "Fill",
		Position = UDim2.fromScale(0.02, 0.16),
		Size = UDim2.fromScale(0.96, 0.68),
		BackgroundColor3 = BLOOD,
		Parent = back,
	})
	gui.Parent = model
	return gui, fill
end

function HealthBar.set(fill: Frame, hp: number, shielded: boolean)
	fill.Size = UDim2.fromScale(0.96 * hp, 0.68)
	fill.BackgroundColor3 = if shielded then SHIELD elseif hp < 0.35 then WOUNDED else BLOOD
end

return HealthBar
