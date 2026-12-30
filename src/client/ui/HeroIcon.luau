-- Card art for a hero: rarity coloured frame with the 3D model in a ViewportFrame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Kit = require(script.Parent.Kit)

local HeroIcon = {}

local FOV = 30
local YAW, PITCH = math.rad(28), math.rad(16)
local heroModels

local function buildModel(heroId, form, skinId)
	if not heroModels then
		local folder = Shared:FindFirstChild("models")
		local source = folder and folder:FindFirstChild("HeroModels")
		if not source then
			return nil
		end
		local ok, result = pcall(require, source)
		if not ok then
			warn(result)
			return nil
		end
		heroModels = result
	end
	local ok, model = pcall(heroModels.build, heroId, form, skinId)
	if not ok then
		warn(model)
		return nil
	end
	return model
end

local function initials(heroId)
	local def = Heroes.get(heroId)
	local text = ""
	for word in string.gmatch(def and def.name or "?", "%S+") do
		text ..= string.sub(word, 1, 1)
	end
	return text
end

local function addViewport(frame, model)
	local viewport = Kit.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Ambient = Color3.fromRGB(170, 170, 185),
		LightColor = Color3.fromRGB(255, 245, 225),
		LightDirection = Vector3.new(-0.4, -1, 0.6),
		Parent = frame,
	}, { Kit.make("UIAspectRatioConstraint", { AspectRatio = 1 }) })
	local box, size = model:GetBoundingBox()
	-- The model faces -Z, so the camera stands on that side, turned a little and raised.
	local direction = CFrame.fromEulerAnglesYXZ(-PITCH, math.pi + YAW, 0).LookVector * -1
	local radius = size.Magnitude / 2
	local distance = radius * 0.92 / math.sin(math.rad(FOV / 2))
	local camera = Kit.make("Camera", {
		FieldOfView = FOV,
		CFrame = CFrame.lookAt(box.Position + direction * distance, box.Position),
		Parent = viewport,
	})
	viewport.CurrentCamera = camera
	model.Parent = viewport
end

-- props are Frame properties (Size, Position, Parent, ...). form is 1..4.
function HeroIcon.create(props, heroId, form, skinId): Frame
	local def = Heroes.get(heroId)
	local rarity = def and Rarities.defs[def.rarity]
	local color = rarity and rarity.color or Kit.colors.gray
	local p = {
		BackgroundColor3 = color:Lerp(Kit.colors.white, 0.35),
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
		Kit.corner(14),
		Kit.stroke(color, 3),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(176, 176, 196)),
		}),
	})
	local model = buildModel(heroId, form or 1, skinId)
	if model then
		addViewport(frame, model)
	else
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
