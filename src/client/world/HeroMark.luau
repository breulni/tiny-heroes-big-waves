-- Where am I: a ring in the colour of your class with a pointer where you look, a soft glow behind your hero, a small
-- arrow over its head and an outline that shows through monsters and defenders. Also in the view over the map while you build.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Store = require(script.Parent.Parent.Store)
local Detail = require(script.Parent.Detail)
local Effects = require(script.Parent.Effects)
local Signs = require(script.Parent.Signs)

local HeroMark = {}

local player = Players.LocalPlayer
local RADIUS = 3.5
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds"
local OVER_HEAD = 6.1 -- studs above the middle of the avatar

local ring: Part? = nil
local arrow: BillboardGui? = nil
local pointer: Part? = nil
local glow: BillboardGui? = nil
local outline: Highlight? = nil
local lamp: PointLight? = nil
local classId: string? = nil

local function hide()
	Signs.drop(ring)
	Signs.drop(arrow)
	Signs.drop(pointer)
	ring, arrow, pointer, classId = nil, nil, nil, nil
	if glow then
		glow:Destroy()
		glow = nil
	end
	if outline then
		outline.Enabled = false
		outline.Adornee = nil
	end
	if lamp then
		lamp:Destroy()
		lamp = nil
	end
end

-- Dark armour in a dark crowd: a cloud of light right behind the hero draws its shape. One drawing, so also on an
-- old phone.
local function halo(root: BasePart, color: Color3): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "OwnGlow"
	gui.Size = UDim2.fromScale(16, 16)
	gui.StudsOffset = Vector3.new(0, 1, -1.6)
	gui.LightInfluence = 0
	gui.Brightness = 1.8
	gui.ResetOnSpawn = false
	local image = Instance.new("ImageLabel")
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.Image = GLOW
	image.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45)
	image.ImageTransparency = 0.05
	image.Parent = gui
	gui.Adornee = root
	gui.Parent = Effects.folder()
	return gui
end

local function step()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local id = player:GetAttribute("Hero")
	local def = id and Classes.defs[id]
	if not Store.get("run") or not character or not root or not def then
		if classId then
			hide()
		end
		return
	end
	if classId ~= id then
		hide()
		classId = id
		ring = Signs.ring(def.color, 22)
		local gui = Signs.badge("arrow", def.color, root, OVER_HEAD, 1)
		-- never smaller than a few dozen pixels, also from high above
		gui.Size = UDim2.new(0.8, 14, 0.8, 14)
		arrow = gui
		local tip = Signs.part("Block", def.color, Enum.Material.Neon, 0)
		tip.Size = Vector3.new(1.3, 0.06, 1.3)
		pointer = tip
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local drop = root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	Signs.lay(ring :: Part, root.Position - Vector3.new(0, drop - 0.2, 0), RADIUS)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
	local tip = pointer :: Part
	tip.CFrame = CFrame.lookAlong(
		root.Position - Vector3.new(0, drop - 0.16, 0) + look * (RADIUS + 0.5),
		look
	) * CFrame.Angles(0, math.pi / 4, 0)
	if not glow or glow.Adornee ~= root then
		if glow then
			glow:Destroy()
		end
		glow = halo(root, def.color)
	end
	if (arrow :: BillboardGui).Adornee ~= root then
		(arrow :: BillboardGui).Adornee = root
	end
	if not outline or not outline.Parent then
		local made = Instance.new("Highlight")
		made.Name = "OwnHero"
		made.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		made.FillTransparency = 0.8
		made.OutlineTransparency = 0.05
		made.Parent = Effects.folder()
		outline = made
	end
	-- a little light of its own, so the armor shows in the shade too
	if not lamp or lamp.Parent ~= root then
		if lamp then
			lamp:Destroy()
		end
		local made = Instance.new("PointLight")
		made.Name = "OwnLight"
		made.Range, made.Brightness = 12, 1.9
		made.Parent = root
		lamp = made
	end
	(lamp :: PointLight).Color = def.color:Lerp(Color3.new(1, 0.94, 0.84), 0.75)
	local own = outline :: Highlight
	if Detail.isLean() then
		own.Enabled = false -- it draws the whole hero a second time
		return
	end
	if own.Adornee ~= character or not own.Enabled then
		own.Adornee = character
		own.Enabled = true
	end
	if own.OutlineColor ~= def.color then
		own.OutlineColor = def.color
		own.FillColor = def.color:Lerp(Color3.new(1, 1, 1), 0.6)
	end
end

function HeroMark.start()
	RunService.RenderStepped:Connect(step)
end

return HeroMark
