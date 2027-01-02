-- The engine under every effect: pooled parts, one shared stepper, a cap, and the visual clock.
-- When a cap is reached new effect parts are simply skipped, so a busy wave can never sink the frame rate.
-- What the effects look like lives in Fx (building blocks), HeroAttacks, HeroSpecials, MonsterDeaths and so on.
local GuiService = game:GetService("GuiService")

local Effects = {}

local CAP = { low = 64, high = 230 }
-- Shapes that cost more than a plain part have their own, lower limit.
local SHAPE_CAP = {
	low = { Coins = 5, Number = 4, Word = 3, Light = 0, Plate = 8, Streak = 10 },
	high = { Coins = 10, Number = 10, Word = 4, Light = 5, Plate = 26, Streak = 30 },
}
local PARKED = CFrame.new(0, 9000, 0) -- moving a part away is much cheaper than unparenting it
local SLOW_MOTION = 0.3

local V3 = Vector3.new

local quality = "high"
local slow = false -- set by the measured frame rate
local frameTime = 1 / 60
local folder = nil
local pools = {}
local live = 0
local liveByShape = {}
local items = {}
local running = false
local visual, lastTick, slowUntil, slowRate = 0, os.clock(), 0, SLOW_MOTION

---------------------------------------------------------------------------
-- quality and time
---------------------------------------------------------------------------

-- Called once per rendered frame. A phone that can't keep up gets fewer effect parts.
function Effects.frame(dt: number)
	frameTime += (dt - frameTime) * 0.05
	if frameTime > 1 / 38 then
		slow = true
	elseif frameTime < 1 / 50 then
		slow = false
	end
end

function Effects.isSlow(): boolean
	return slow or quality == "low"
end

function Effects.setQuality(value)
	quality = if value == "low" then "low" else "high"
end

local reduced, reducedAt = false, -10
function Effects.reducedMotion(): boolean
	if os.clock() - reducedAt > 5 then
		reducedAt = os.clock()
		pcall(function()
			reduced = GuiService.ReducedMotionEnabled
		end)
	end
	return reduced
end

-- Seconds on the visual clock: runs along with real time, except during slow motion.
function Effects.clock(): number
	local now = os.clock()
	local passed = now - lastTick
	lastTick = now
	visual += passed * (if now < slowUntil then slowRate else 1)
	return visual
end

function Effects.timeScale(): number
	return if os.clock() < slowUntil then slowRate else 1
end

-- Only what you see slows down; the server never waits.
function Effects.slowMotion(seconds: number, rate: number?)
	if not Effects.reducedMotion() then
		Effects.clock()
		slowUntil, slowRate = os.clock() + seconds, rate or SLOW_MOTION
	end
end

---------------------------------------------------------------------------
-- parts
---------------------------------------------------------------------------

function Effects.folder(): Folder
	if not folder or folder.Parent ~= workspace then
		folder = workspace:FindFirstChild("Effects")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Effects"
			folder.Parent = workspace
		end
	end
	return folder
end

local function textBoard(part, font)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 30)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextScaled = true
	label.TextStrokeColor3 = Color3.fromRGB(14, 15, 22)
	label.Parent = gui
end

local OSWALD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)

local extras = {
	Coins = function(part)
		textBoard(part, OSWALD)
	end,
	Number = function(part)
		textBoard(part, OSWALD)
	end,
	Word = function(part)
		textBoard(part, OSWALD)
	end,
	Light = function(part)
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Parent = part
	end,
	-- a flat picture on the ground
	Plate = function(part)
		local decal = Instance.new("Decal")
		decal.Face = Enum.NormalId.Top
		decal.Parent = part
	end,
	-- something that leaves a trail
	Streak = function(part)
		part.Shape = Enum.PartType.Ball
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Name, bottom.Name = "Top", "Bottom"
		top.Parent, bottom.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.FaceCamera = true
		trail.LightEmission = 0.45
		trail.LightInfluence = 0
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.Enabled = false
		trail.Parent = part
	end,
	Egg = function(part)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end,
	Wedge = function(part)
		part.Shape = Enum.PartType.Wedge
	end,
}
local INVISIBLE = { Coins = true, Number = true, Word = true, Light = true, Plate = true }

local function createPart(shape)
	local p = Instance.new("Part")
	p.Name = shape
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Size = V3(0.2, 0.2, 0.2)
	if extras[shape] then
		extras[shape](p)
	else
		p.Shape = Enum.PartType[shape]
	end
	p.CFrame = PARKED
	p.Parent = Effects.folder()
	return p
end

local function acquire(shape)
	local level = if Effects.isSlow() then "low" else "high"
	local ofShape = liveByShape[shape] or 0
	if live >= CAP[level] or ofShape >= (SHAPE_CAP[level][shape] or math.huge) then
		return nil
	end
	live += 1
	liveByShape[shape] = ofShape + 1
	local pool = pools[shape]
	local part = pool and table.remove(pool)
	if not part or not part.Parent then
		part = createPart(shape)
	end
	return part
end

local function release(shape, part)
	live -= 1
	liveByShape[shape] -= 1
	if shape == "Streak" then
		part.Trail.Enabled = false
	elseif shape == "Light" then
		part.PointLight.Enabled = false
	end
	part.CFrame = PARKED
	pools[shape] = pools[shape] or {}
	table.insert(pools[shape], part)
end

local function prepare(item, part)
	if INVISIBLE[item.shape] then
		part.Transparency = 1
		return
	end
	part.Color = item.color
	part.Material = item.material
	part.Transparency = 0
end

local function drop(index)
	items[index] = items[#items]
	items[#items] = nil
end

local function step()
	local now = Effects.clock()
	for i = #items, 1, -1 do
		local item = items[i]
		if now < item.start then
			continue
		end
		local a = if item.duration > 0 then math.min((now - item.start) / item.duration, 1) else 1
		if not item.shape then
			-- a plain timed job, see Effects.animate and Effects.after
			local ok, keep = pcall(item.update, a)
			if a >= 1 or not ok or keep == false then
				drop(i)
				if not ok then
					warn("Effects: " .. tostring(keep))
				end
			end
			continue
		end
		local part = item.part
		local fresh = part == nil
		if fresh then
			part = acquire(item.shape)
			if not part then
				drop(i)
				continue
			end
			item.part = part
			prepare(item, part)
		end
		local ok, err = pcall(item.update, part, a)
		if fresh and ok and item.shape == "Streak" then
			-- only now that it is in place, or the trail starts in the sky
			part.Trail:Clear()
			part.Trail.Enabled = true
		elseif fresh and item.shape == "Light" then
			part.PointLight.Enabled = true
		end
		if a >= 1 or not ok then
			release(item.shape, part)
			drop(i)
			if not ok then
				warn("Effects: " .. tostring(err))
			end
		end
	end
end

-- One shared stepper (instead of tweens per part) so effects also run in edit mode and idle costs nothing.
local function run()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #items > 0 do
			step()
			task.wait()
		end
		running = false
	end)
end

-- Shows a pooled part for `duration` seconds and calls update(part, a) every frame, a going from 0 to 1.
-- Update has to set Size and CFrame, and Transparency when it is not 0.
function Effects.emit(delay: number, duration: number, shape: string, color, material, update)
	table.insert(items, {
		start = Effects.clock() + delay,
		duration = duration,
		shape = shape,
		color = color,
		material = material or Enum.Material.SmoothPlastic,
		update = update,
	})
	run()
end

-- Runs update(a) every frame for `duration` seconds (a goes 0 to 1). Return false to stop early.
function Effects.animate(duration: number, update: (number) -> boolean?, delay: number?)
	table.insert(items, { start = Effects.clock() + (delay or 0), duration = duration, update = update })
	run()
end

-- Runs a function once, on the visual clock.
function Effects.after(delay: number, action: () -> ())
	if delay <= 0 then
		action()
		return
	end
	Effects.animate(0, action, delay)
end

-- Half the number on a slow phone.
function Effects.count(n: number): number
	return if Effects.isSlow() then math.max(1, math.floor(n / 2)) else n
end

return Effects
