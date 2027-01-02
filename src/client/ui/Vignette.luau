-- Coloured light creeping in from the edges of the whole screen: embers during a War Cry, a red flash when the
-- crystal is hit. Only frames, never takes input.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)

local Vignette = {}

local EMBERS = 14
-- anchor, position, size, gradient direction
local EDGES = {
	{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0.15, 1), 0 },
	{ Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(0.15, 1), 180 },
	{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.16), 90 },
	{ Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.26), 270 },
}

local gui, edges, embers
local token = 0 -- every new effect makes the running one stop
local burning = false

local function build()
	gui = Kit.make("ScreenGui", {
		Name = "Vignette",
		ResetOnSpawn = false,
		DisplayOrder = -1,
		ScreenInsets = Enum.ScreenInsets.None,
		Enabled = false,
	})
	edges, embers = {}, {}
	for i, edge in EDGES do
		edges[i] = Kit.make("Frame", {
			AnchorPoint = edge[1],
			Position = edge[2],
			Size = edge[3],
			BackgroundTransparency = 1,
			Parent = gui,
		}, {
			Kit.make("UIGradient", { Rotation = edge[4], Transparency = NumberSequence.new(0, 1) }),
		})
	end
	for i = 1, EMBERS do
		embers[i] = Kit.make("Frame", {
			Rotation = 45,
			Size = UDim2.fromOffset(3 + i % 4, 3 + i % 4),
			BackgroundColor3 = if i % 3 == 0 then Kit.colors.gold else Color3.fromRGB(255, 98, 40),
			BackgroundTransparency = 1,
			Parent = gui,
		})
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function show(color: Color3, transparency: number, seconds: number): number
	token += 1
	gui.Enabled = true
	for _, edge in edges do
		edge.BackgroundColor3 = color
		TweenService:Create(edge, TweenInfo.new(seconds), { BackgroundTransparency = transparency }):Play()
	end
	return token
end

local function hide(seconds: number)
	burning = false
	local mine = show(edges[1].BackgroundColor3, 1, seconds)
	task.delay(seconds, function()
		if token == mine then
			gui.Enabled = false
		end
	end)
end

-- Sparks drift up along both sides, away from the middle where the fight is.
local function rise(ember, index, mine)
	while token == mine do
		local side = if index % 2 == 0 then math.random() * 0.2 else 1 - math.random() * 0.2
		local seconds = 0.9 + math.random() * 0.9
		ember.Position = UDim2.fromScale(side, 1.02)
		ember.BackgroundTransparency = 0
		TweenService:Create(ember, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(side + (math.random() - 0.5) * 0.08, 0.2 + math.random() * 0.4),
			BackgroundTransparency = 1,
		}):Play()
		task.wait(seconds)
	end
end

function Vignette.burn(seconds: number)
	burning = true
	local mine = show(Color3.fromRGB(255, 84, 24), 0.54, 0.25)
	if not GuiService.ReducedMotionEnabled then
		for i, ember in embers do
			task.delay(i * 0.07, rise, ember, i, mine)
		end
	end
	task.delay(seconds, function()
		if token == mine then
			hide(0.6)
		end
	end)
end

function Vignette.flash(color: Color3, transparency: number?)
	if burning then
		return -- the War Cry matters more than one lost life
	end
	local profile = Store.get("profile")
	if profile and profile.settings and profile.settings.flash == false then
		return
	end
	local mine = show(color, transparency or 0.35, 0.08)
	task.delay(0.12, function()
		if token == mine then
			hide(0.6)
		end
	end)
end

function Vignette.stop()
	if gui.Enabled then
		hide(0)
	end
end

function Vignette.start()
	build()
end

return Vignette
