-- Where am I: a thin ring in the colour of your class under your hero, a small arrow over its head and an outline
-- that shows through monsters and defenders. Also in the view over the map while you build.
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
local RADIUS = 2.8
local OVER_HEAD = 5.6 -- studs above the middle of the avatar

local ring: Part? = nil
local arrow: BillboardGui? = nil
local outline: Highlight? = nil
local lamp: PointLight? = nil
local classId: string? = nil

local function hide()
	Signs.drop(ring)
	Signs.drop(arrow)
	ring, arrow, classId = nil, nil, nil
	if outline then
		outline.Enabled = false
		outline.Adornee = nil
	end
	if lamp then
		lamp:Destroy()
		lamp = nil
	end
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
		ring = Signs.ring(def.color, 11)
		local gui = Signs.badge("arrow", def.color, root, OVER_HEAD, 1)
		-- never smaller than a few dozen pixels, also from high above
		gui.Size = UDim2.new(0.8, 14, 0.8, 14)
		arrow = gui
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local drop = root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	Signs.lay(ring :: Part, root.Position - Vector3.new(0, drop - 0.2, 0), RADIUS)
	if (arrow :: BillboardGui).Adornee ~= root then
		(arrow :: BillboardGui).Adornee = root
	end
	if not outline or not outline.Parent then
		local made = Instance.new("Highlight")
		made.Name = "OwnHero"
		made.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		made.FillTransparency = 1
		made.OutlineTransparency = 0.35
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
		made.Range, made.Brightness = 12, 2.4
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
		own.OutlineColor = def.color
		own.Enabled = true
	end
	if own.OutlineColor ~= def.color then
		own.OutlineColor = def.color
	end
end

function HeroMark.start()
	RunService.RenderStepped:Connect(step)
end

return HeroMark
