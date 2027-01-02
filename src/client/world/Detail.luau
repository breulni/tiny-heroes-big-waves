-- How much of the world this device draws. A small old phone gets the same fight without true shadows, the forest on
-- the hills, stains, sunbeams, trinkets and the outline of the hero. Any device that cannot keep up goes there too.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Store = require(script.Parent.Parent.Store)

local Detail = {}

-- a touch screen no bigger than this is a phone of ten years ago (iPhone SE, 7 and 8: 667 x 375)
local SMALL = Vector2.new(740, 390)
local SLOW = 42 -- frames per second
local PATIENCE = 6 -- seconds in a row below that
local TRINKET = 8 -- studs corner to corner: loose decoration nobody misses on a small screen
local LANDMARK = 30 -- studs high: these always stay
local lean = false
local slowFor = 0
local waiting = {}

local function paint(arena: Instance)
	local off = if lean then 1 else 0
	local function fade(folder: Instance?, class: string)
		for _, item in folder and folder:GetDescendants() or {} do
			if item:IsA(class) then
				(item :: any).LocalTransparencyModifier = off
			end
		end
	end
	local decor = arena:FindFirstChild("Decor")
	fade(arena:FindFirstChild("Forest"), "BasePart")
	fade(arena:FindFirstChild("GroundDetail"), "Decal")
	-- loose stones and tufts; a small piece of a cart stays, otherwise half a cart floats there
	for _, item in decor and decor:GetDescendants() or {} do
		if
			item:IsA("BasePart")
			and item.Size.Magnitude < TRINKET
			and not item:FindFirstAncestorWhichIsA("Model"):IsDescendantOf(decor)
		then
			item.LocalTransparencyModifier = off
		end
	end
	-- shafts of sunlight: every strip is a draw call
	local air = decor and decor:FindFirstChild("Air")
	for _, strip in air and air:GetDescendants() or {} do
		if strip:IsA("Beam") then
			strip.Enabled = not lean
		end
	end
	-- two in three of the smaller things beside the road
	local index = 0
	for _, prop in decor and decor:GetChildren() or {} do
		if prop:IsA("Model") and prop:GetExtentsSize().Y < LANDMARK then
			index += 1
			if index % 3 ~= 0 then
				fade(prop, "BasePart")
			end
		end
	end
end

local function arenas(action: (Instance) -> ())
	for _, child in workspace:GetChildren() do
		if string.sub(child.Name, 1, 6) == "Arena_" then
			action(child)
		end
	end
end

local function goLean()
	if not lean then
		lean = true
		Lighting.GlobalShadows = false
		arenas(paint)
		for _, action in waiting do
			action()
		end
	end
end

-- Calls the action the moment this device goes to the light world. Not when it was there already.
function Detail.onLean(action: () -> ())
	table.insert(waiting, action)
end

function Detail.isLean(): boolean
	return lean
end

local function look()
	local camera = workspace.CurrentCamera
	local size = camera and camera.ViewportSize or Vector2.zero
	local long, short = math.max(size.X, size.Y), math.min(size.X, size.Y)
	if UserInputService.TouchEnabled and short > 1 and long <= SMALL.X and short <= SMALL.Y then
		goLean()
	end
end

function Detail.start()
	look()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(look)
	end
	workspace.ChildAdded:Connect(function(child)
		if lean and string.sub(child.Name, 1, 6) == "Arena_" then
			task.wait(1) -- until the parts are here
			paint(child)
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if lean or not Store.get("run") then
			return
		end
		-- one long hitch is not a slow phone
		slowFor = if dt > 1 / SLOW then slowFor + math.min(dt, 0.1) else math.max(0, slowFor - dt * 2)
		if slowFor > PATIENCE then
			goLean()
		end
	end)
end

return Detail
