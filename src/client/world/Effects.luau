-- Attack, special and feedback effects. Parts are pooled and capped so a busy wave stays cheap;
-- when the cap is reached new effect parts are simply skipped.
-- All positions are foot level (model Root) world positions; launch and hit heights are added here.
local GuiService = game:GetService("GuiService")

local Effects = {}

local CAP = { low = 56, high = 130 }
local MAX_COINS = 12

local quality = "high"
local slow = false -- set by the measured frame rate
local frameTime = 1 / 60
local folder = nil
local pools = {}
local live = 0
local liveCoins = 0
local items = {}
local running = false

local V3, C = Vector3.new, Color3.fromRGB
local Neon, Smooth = Enum.Material.Neon, Enum.Material.SmoothPlastic
local LAUNCH, HIT = V3(0, 3, 0), V3(0, 1.5, 0)
local WHITE, GOLD = C(255, 255, 255), C(255, 205, 60)

local function getFolder()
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

local function createPart(shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "Text" then
		p.Size = V3(0.2, 0.2, 0.2)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(90, 30)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.Parent = p
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = GOLD
		label.TextStrokeColor3 = C(80, 45, 0)
		label.Parent = gui
	elseif shape == "Egg" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	else
		p.Shape = Enum.PartType[shape]
	end
	return p
end

local function low()
	return slow or quality == "low"
end

local function acquire(shape)
	if live >= CAP[if low() then "low" else "high"] or (shape == "Text" and liveCoins >= MAX_COINS) then
		return nil
	end
	live += 1
	if shape == "Text" then
		liveCoins += 1
	end
	local pool = pools[shape]
	return pool and table.remove(pool) or createPart(shape)
end

local function release(shape, part)
	live -= 1
	if shape == "Text" then
		liveCoins -= 1
	end
	part.Parent = nil
	pools[shape] = pools[shape] or {}
	table.insert(pools[shape], part)
end

local function drop(index)
	items[index] = items[#items]
	items[#items] = nil
end

local function step()
	local now = os.clock()
	for i = #items, 1, -1 do
		local item = items[i]
		if now < item.start then
			continue
		end
		if not item.shape then
			-- a plain timed job, see Effects.animate
			local a = math.min((now - item.start) / item.duration, 1)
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
			part.Color = item.color
			part.Material = item.material
			part.Transparency = item.shape == "Text" and 1 or 0
		end
		local a = math.min((now - item.start) / item.duration, 1)
		local ok, err = pcall(item.update, part, a)
		if fresh and ok then
			part.Parent = getFolder()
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
local function emit(delay, duration, shape, color, material, update)
	table.insert(items, {
		start = os.clock() + delay,
		duration = duration,
		shape = shape,
		color = color,
		material = material or Smooth,
		update = update,
	})
	if not running then
		running = true
		task.spawn(function()
			while #items > 0 do
				step()
				task.wait()
			end
			running = false
		end)
	end
end

local function count(n)
	return low() and math.max(1, math.floor(n / 2)) or n
end

local function reduced()
	local ok, value = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and value
end

local function rand(a, b)
	return a + math.random() * (b - a)
end

local function randomFlat()
	local angle = math.random() * math.pi * 2
	return V3(math.cos(angle), 0, math.sin(angle))
end

local function flat(angle)
	return V3(math.cos(angle), 0, math.sin(angle))
end

-- Runs update(a) every frame for `duration` seconds (a goes 0 to 1). Return false to stop early.
function Effects.animate(duration: number, update: (number) -> boolean?)
	emit(0, duration, nil, WHITE, Smooth, update)
end

-- Called once per rendered frame. A phone that can't keep up gets fewer effect parts.
function Effects.frame(dt: number)
	frameTime += (dt - frameTime) * 0.05
	if frameTime > 1 / 32 then
		slow = true
	elseif frameTime < 1 / 45 then
		slow = false
	end
end

function Effects.isSlow(): boolean
	return low()
end

---------------------------------------------------------------------------
-- building blocks
---------------------------------------------------------------------------

local function puff(pos, color, from, to, duration, delay, rise, material, alpha)
	emit(delay or 0, duration, "Ball", color, material, function(p, a)
		local s = from + (to - from) * math.sqrt(a)
		p.Size = V3(s, s, s)
		p.CFrame = CFrame.new(pos + V3(0, (rise or 0) * a, 0))
		p.Transparency = (alpha or 0) + (1 - (alpha or 0)) * a * a
	end)
end

local function flash(pos, color, size, duration, delay)
	if not reduced() then
		puff(pos, color, size * 0.4, size, duration, delay, 0, Neon, 0.25)
	end
end

-- flat shockwave disc (cylinder axis is X, so it is rolled upright)
local function ring(pos, color, from, to, duration, delay, rise, material)
	emit(delay or 0, duration, "Cylinder", color, material, function(p, a)
		local d = (from + (to - from) * math.sqrt(a)) * 2
		p.Size = V3(0.2, d, d)
		p.CFrame = CFrame.new(pos + V3(0, 0.2 + (rise or 0) * a, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		p.Transparency = 0.35 + 0.65 * a
	end)
end

local function pillar(pos, color, height, width, duration, delay)
	emit(delay or 0, duration, "Cylinder", color, Neon, function(p, a)
		local h = height * math.min(a * 4, 1)
		local w = width * (1 - a * a * 0.8)
		p.Size = V3(math.max(h, 0.1), w, w)
		p.CFrame = CFrame.new(pos + V3(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		p.Transparency = 0.45 + 0.55 * a
	end)
end

local function beam(a0, a1, thickness, color, duration, delay, material)
	local length = (a1 - a0).Magnitude
	if length < 0.05 then
		return
	end
	local cf = CFrame.lookAt((a0 + a1) / 2, a1)
	emit(delay or 0, duration, "Block", color, material or Neon, function(p, a)
		local t = thickness * (1 - a * 0.6)
		p.Size = V3(t, t, length)
		p.CFrame = cf
		p.Transparency = a * a
	end)
end

-- small bits thrown out under gravity
local function debris(pos, color, n, size, speed, duration, delay, material)
	for _ = 1, count(n) do
		local velocity = randomFlat() * rand(speed * 0.3, speed) + V3(0, rand(speed * 0.7, speed * 1.5), 0)
		local spin = V3(rand(-9, 9), rand(-9, 9), rand(-9, 9))
		emit(delay or 0, duration, "Block", color, material, function(p, a)
			local t = a * duration
			p.Size = V3(size, size, size) * (1 - a * 0.5)
			p.CFrame = CFrame.new(pos + velocity * t + V3(0, -40 * t * t, 0))
				* CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t)
			p.Transparency = a * a
		end)
	end
end

local function arc(from, to, height, size, shape, color, material, duration, delay, spin)
	emit(delay or 0, duration, shape, color, material, function(p, a)
		local pos = from:Lerp(to, a) + V3(0, height * 4 * a * (1 - a), 0)
		p.Size = size
		p.CFrame = CFrame.new(pos) * CFrame.Angles(spin * a, spin * a * 0.6, 0)
		p.Transparency = 0
	end)
end

local function bolt(from, to, width, color, duration, delay)
	local previous = from
	for i = 1, 3 do
		local point = from:Lerp(to, i / 3)
		if i < 3 then
			point += V3(rand(-1.5, 1.5), rand(-1.2, 1.2), rand(-1.5, 1.5))
		end
		beam(previous, point, width, color, duration, delay)
		previous = point
	end
end

local function vine(pos, height, width, delay, hold)
	local lean = CFrame.Angles(rand(-0.35, 0.35), rand(0, 6), rand(-0.35, 0.35))
	local total = 0.15 + hold + 0.2
	emit(delay, total, "Block", C(55, 150 + math.random(0, 50), 50), Smooth, function(p, a)
		local t = a * total
		local grow = math.min(t / 0.15, 1) * math.min((total - t) / 0.2, 1)
		local h = math.max(height * grow, 0.1)
		p.Size = V3(width, h, width)
		p.CFrame = CFrame.new(pos) * lean * CFrame.new(0, h / 2, 0)
		p.Transparency = 0
	end)
end

-- a few fading puffs along a lobbed path, so the throw reads from far away
local function trail(from, to, height, color, size, duration, delay)
	for i = 1, count(4) do
		local a = i / 5
		local point = from:Lerp(to, a) + V3(0, height * 4 * a * (1 - a), 0)
		puff(point, color, size, size * 0.3, 0.22, delay + duration * a, 0, Smooth, 0.3)
	end
end

local function explosion(pos, radius, delay)
	puff(pos, C(255, 150, 30), 1, radius * 1.3, 0.25, delay, 0, Neon, 0.1)
	puff(pos, C(255, 230, 120), 0.5, radius * 0.7, 0.18, delay, 0, Neon)
	for _ = 1, count(3) do
		local offset = randomFlat() * rand(0, radius * 0.4)
		puff(pos + offset, C(90, 85, 90), 1.2, radius * 0.7, 0.5, delay + 0.05, rand(2, 4), Smooth, 0.3)
	end
end

local function fire(origin, target, delay, duration, size, bright)
	local hot, cool = bright and C(255, 250, 190) or C(255, 215, 60), C(235, 60, 20)
	emit(delay, duration, "Ball", hot, Neon, function(p, a)
		local s = 0.6 + (size - 0.6) * a
		p.Size = V3(s, s, s)
		p.Color = hot:Lerp(cool, a)
		p.CFrame = CFrame.new(origin:Lerp(target, a))
		p.Transparency = 0.1 + 0.9 * a * a
	end)
end

---------------------------------------------------------------------------
-- hero attacks
---------------------------------------------------------------------------

local attacks = {}

function attacks.BakerBram(ctx)
	local target = ctx.targets[1] + HIT
	local s = ctx.scale
	local size = V3(3.2, 2, 2.2) * s
	local crust = ctx.tint(C(225, 150, 65))
	arc(ctx.from, target, 7, size, "Egg", crust, Smooth, 0.34, 0.08, 9)
	trail(ctx.from, target, 7, C(255, 232, 180), 1.3 * s, 0.34, 0.08)
	ring(ctx.targets[1], ctx.tint(C(255, 220, 150)), 1, ctx.radius or 7, 0.3, 0.42)
	puff(target, C(255, 236, 190), 1.5, 4.5 * s, 0.3, 0.42, 1, Smooth, 0.25)
	debris(target, C(235, 190, 110), 6, 0.7 * s, 14, 0.4, 0.42)
end

function attacks.FisherFinn(ctx)
	for _, foot in ctx.targets do
		local target = foot + HIT
		local from, s = ctx.from, ctx.scale
		local function hookAt(a)
			return from:Lerp(target, a < 0.45 and a / 0.45 or 1 - (a - 0.45) / 0.55)
		end
		emit(0, 0.34, "Block", ctx.tint(C(230, 245, 255)), Neon, function(p, a)
			local tip = hookAt(a)
			local length = math.max((tip - from).Magnitude, 0.05)
			p.Size = V3(0.3 * s, 0.3 * s, length)
			p.CFrame = CFrame.lookAt((from + tip) / 2, target)
			p.Transparency = 0
		end)
		emit(0, 0.34, "Ball", ctx.tint(C(255, 80, 70)), ctx.material, function(p, a)
			p.Size = V3(1.3, 1.3, 1.3) * s
			p.CFrame = CFrame.new(hookAt(a))
			p.Transparency = 0
		end)
		puff(target, ctx.tint(C(110, 200, 255)), 1, 4 * s, 0.25, 0.15, 1, Smooth, 0.2)
		debris(target, C(150, 215, 255), 3, 0.45 * s, 10, 0.3, 0.15)
	end
end

function attacks.BeeKeeperBea(ctx)
	local bees = count(2)
	for _, foot in ctx.targets do
		for _ = 1, bees do
			local target = foot + HIT + V3(rand(-1, 1), rand(-0.5, 1), rand(-1, 1))
			local phase, s = rand(0, 6), ctx.scale
			emit(rand(0, 0.06), 0.34, "Egg", ctx.tint(C(255, 205, 30)), ctx.material, function(p, a)
				local wobble = V3(math.sin(a * 18 + phase), math.cos(a * 23 + phase), 0)
					* 0.8
					* math.sin(a * math.pi)
				p.Size = V3(1.25, 1, 1.25) * s
				p.CFrame = CFrame.new(ctx.from:Lerp(target, a) + wobble)
				p.Transparency = 0
			end)
		end
		puff(foot + HIT, C(255, 240, 150), 0.4, 1.8 * ctx.scale, 0.2, 0.3, 0, Smooth, 0.3)
	end
end

function attacks.BlacksmithBerta(ctx)
	for _, foot in ctx.targets do
		local s = ctx.scale
		-- handle and head swing down together around a point beside the target
		local away = (ctx.from - foot) * V3(1, 0, 1)
		away = away.Magnitude > 0.1 and away.Unit or V3(0, 0, 1)
		local swing = CFrame.lookAt(foot + HIT + away * 3 * s, foot + HIT)
		local function part(offset, size, color)
			emit(0, 0.22, "Block", color, ctx.material, function(p, a)
				local angle = math.rad(75) * (1 - math.min(a * 1.5, 1) ^ 2)
				p.Size = size * s
				p.CFrame = swing * CFrame.Angles(angle, 0, 0) * CFrame.new(offset * s)
				p.Transparency = 0
			end)
		end
		part(V3(0, 0, -1.6), V3(0.55, 0.55, 3), C(140, 90, 50))
		part(V3(0, 0, -3.2), V3(1.8, 2.8, 1.7), ctx.tint(C(160, 168, 188)))
		ring(foot, ctx.tint(C(255, 235, 170)), 0.5, 4.5 * s, 0.22, 0.14)
		flash(foot + HIT, C(255, 240, 190), 3 * s, 0.12, 0.14)
		debris(foot + HIT, ctx.tint(C(255, 210, 60)), 4, 0.3 * s, 15, 0.25, 0.14, Neon)
	end
end

function attacks.GardenerGwen(ctx)
	for _, foot in ctx.targets do
		for i = 1, count(3) do
			local offset = flat(i * 2.1) * 0.9 * ctx.scale
			vine(foot + offset, rand(3, 4.5) * ctx.scale, 0.65 * ctx.scale, rand(0.1, 0.18), 0.4)
			puff(
				foot + offset + V3(0, 3.5 * ctx.scale, 0),
				C(140, 220, 90),
				1.3,
				0.4,
				0.35,
				0.3,
				1,
				Smooth,
				0.1
			)
		end
		ring(foot, ctx.tint(C(130, 200, 70)), 0.5, 2.5 * ctx.scale, 0.35, 0.1)
		if ctx.champion then
			puff(foot + HIT, C(255, 120, 190), 0.4, 2, 0.4, 0.2, 2, Neon, 0.2)
		end
	end
end

function attacks.PiratePip(ctx)
	local target = ctx.targets[1] + HIT
	local d = 2 * ctx.scale
	arc(
		ctx.from,
		target,
		4,
		V3(d, d, d),
		"Ball",
		ctx.champion and C(255, 170, 40) or C(35, 35, 45),
		ctx.champion and Neon or Smooth,
		0.3,
		0,
		0
	)
	puff(ctx.from, C(220, 220, 225), 1, 3.8 * ctx.scale, 0.3, 0, 1, Smooth, 0.25)
	flash(ctx.from, C(255, 210, 90), 3 * ctx.scale, 0.12, 0)
	trail(ctx.from, target, 4, C(200, 200, 210), 1.4 * ctx.scale, 0.3, 0)
	explosion(target, ctx.radius or 4.5, 0.3)
end

function attacks.WizardWisp(ctx)
	local color = ctx.champion and C(225, 190, 255) or C(120, 210, 255)
	local previous = ctx.from
	for i, foot in ctx.targets do
		local point = foot + HIT
		local delay = (i - 1) * 0.02
		bolt(previous, point, 0.65 * ctx.scale, color, 0.22, delay)
		flash(point, C(235, 245, 255), 2 * ctx.scale, 0.12, delay)
		puff(point, ctx.tint(color), 0.5, 2.2 * ctx.scale, 0.2, delay, 0, Neon, 0.3)
		previous = point
	end
end

function attacks.DragonPupDodo(ctx)
	local reach = 0
	for _, foot in ctx.targets do
		reach = math.max(reach, (foot + HIT - ctx.from).Magnitude)
	end
	local aim = ctx.targets[1] + HIT - ctx.from
	local direction = aim.Magnitude > 0.1 and aim.Unit or V3(0, 0, -1)
	local rotation = CFrame.lookAt(Vector3.zero, direction)
	for i = 1, count(10) do
		local spread = rotation * CFrame.Angles(rand(-0.15, 0.15), rand(-0.45, 0.45), 0)
		local target = ctx.from + spread.LookVector * (reach + rand(0, 3))
		fire(ctx.from, target, (i - 1) * 0.012, rand(0.2, 0.3), rand(2, 3.2) * ctx.scale, ctx.champion)
	end
end

function Effects.attack(heroId, form, fromPos, targetPositions, radius)
	local play = attacks[heroId]
	if not play or #targetPositions == 0 then
		return
	end
	local champion = form == 4
	play({
		from = fromPos + LAUNCH,
		targets = targetPositions,
		radius = radius,
		champion = champion,
		scale = champion and 1.45 or 0.9 + 0.1 * form,
		material = champion and Neon or Smooth,
		tint = function(color)
			return champion and color:Lerp(WHITE, 0.2) or color
		end,
	})
end

---------------------------------------------------------------------------
-- special attacks
---------------------------------------------------------------------------

local specials = {}

-- something heavy falling from the sky; parts are { offset, size, color }
local function fall(ground, parts, height, duration, linger)
	for _, part in parts do
		local offset, size, color = part[1], part[2], part[3]
		emit(0, duration + linger, "Block", color, Smooth, function(p, a)
			local t = a * (duration + linger)
			local progress = math.min(t / duration, 1)
			p.Size = size
			p.CFrame = CFrame.new(ground + offset + V3(0, height * (1 - progress * progress), 0))
			p.Transparency = math.clamp((t - duration) / linger * 2 - 1, 0, 1)
		end)
	end
end

function specials.GiantLoaf(from, targets, radius)
	local ground = targets[1] or from
	local crust, score = C(215, 140, 55), C(250, 215, 140)
	fall(ground, {
		{ V3(0, 2.5, 0), V3(11, 4, 6), crust },
		{ V3(0, 4.8, 0), V3(9, 1.6, 4.6), crust },
		{ V3(-2.6, 5.7, 0), V3(0.8, 0.3, 4), score },
		{ V3(0, 5.7, 0), V3(0.8, 0.3, 4), score },
		{ V3(2.6, 5.7, 0), V3(0.8, 0.3, 4), score },
	}, 35, 0.45, 0.7)
	local r = radius or 12
	ring(ground, C(255, 215, 140), 3, r, 0.5, 0.45)
	ring(ground, WHITE, 2, r * 0.6, 0.35, 0.5)
	debris(ground + HIT, score, 16, 1, 22, 0.7, 0.45)
	for i = 1, count(8) do
		puff(ground + flat(i * math.pi / 4) * 6, C(235, 210, 170), 2, 5, 0.5, 0.45, 2, Smooth, 0.35)
	end
end

function specials.BigCatch(from, targets, radius)
	local muzzle = from + LAUNCH
	local rope = C(235, 250, 255)
	ring(from, C(90, 190, 255), 2, radius or 22, 0.6, 0)
	for i, foot in targets do
		if i > 14 then
			break
		end
		local target = foot + HIT
		beam(muzzle, target, 0.3, rope, 0.45, 0)
		for turn = 0, 1 do
			emit(0.1, 0.8, "Block", rope, Neon, function(p, a)
				local drag = math.clamp((a - 0.35) / 0.65, 0, 1)
				p.Size = V3(3.6, 0.2, 0.2)
				p.CFrame = CFrame.new(target:Lerp(muzzle, drag * 0.4))
					* CFrame.Angles(0, turn * math.pi / 2 + a * 2, 0)
				p.Transparency = drag
			end)
		end
		puff(target, C(120, 210, 255), 1, 4, 0.4, 0.1, 2, Smooth, 0.3)
	end
end

function specials.QueensSwarm(from, _targets, radius)
	local r = radius or 17
	local center = from + V3(0, 2.5, 0)
	ring(from, C(255, 215, 40), 2, r, 0.6, 0)
	-- the queen herself circles above the swarm
	for index, part in
		{
			{ V3(3, 2.4, 4), C(255, 205, 30) },
			{ V3(3.2, 2.5, 0.9), C(60, 40, 20) },
			{ V3(7, 0.3, 2.2), C(225, 245, 255) },
		}
	do
		emit(0, 4.7, "Egg", part[2], Smooth, function(p, a)
			local t = a * 4.7
			local angle = t * 2.2
			local flap = if index == 3 then math.sin(t * 40) * 0.5 else 0
			p.Size = part[1]
			p.CFrame = CFrame.new(center + flat(angle) * r * 0.55 + V3(0, 5, 0))
				* CFrame.Angles(0, -angle, flap)
			p.Transparency = math.clamp((a - 0.9) * 10, 0, 1)
		end)
	end
	for i = 1, count(28) do
		local orbit, phase = rand(3, r), rand(0, 6)
		local turn = rand(1.8, 3.2) * (i % 2 == 0 and 1 or -1)
		emit(rand(0, 0.3), 4.7, "Ball", i % 5 == 0 and C(60, 40, 20) or C(255, 205, 30), Neon, function(p, a)
			local t = a * 4.7
			local angle = phase + turn * t
			local spread = orbit * math.min(t * 2, 1)
			p.Size = V3(1, 1, 1)
			p.CFrame = CFrame.new(center + flat(angle) * spread + V3(0, math.sin(t * 7 + phase) * 1.5, 0))
			p.Transparency = math.clamp((a - 0.9) * 10, 0, 1)
		end)
	end
end

function specials.AnvilDrop(from, targets, radius)
	local ground = targets[1] or from
	local iron, dark = C(105, 110, 130), C(70, 72, 90)
	fall(ground, {
		{ V3(0, 0.6, 0), V3(5, 1.2, 4), dark },
		{ V3(0, 2.2, 0), V3(3, 2, 2.4), iron },
		{ V3(0, 4.2, 0), V3(8, 2, 3.6), iron },
	}, 40, 0.35, 0.8)
	ring(ground, C(255, 200, 80), 2, radius or 10, 0.4, 0.35)
	ring(ground, WHITE, 1, 6, 0.25, 0.35)
	flash(ground + HIT, C(255, 230, 150), 10, 0.2, 0.35)
	debris(ground + HIT, C(255, 180, 40), 14, 0.6, 26, 0.5, 0.35, Neon)
end

function specials.BrambleWall(from, targets, radius)
	local r = (radius or 18) * 0.85
	ring(from, C(110, 190, 60), 2, r, 0.5, 0)
	for i, foot in targets do
		if i > 12 then
			break
		end
		for j = 1, count(3) do
			vine(foot + flat(j * 2.1) * 1.4, rand(3, 4.5), 0.6, 0.05, 2.8)
		end
	end
	local n = count(16)
	for i = 1, n do
		vine(from + flat(i / n * math.pi * 2) * r, rand(3, 5), 0.9, i * 0.012, 2.6)
	end
end

function specials.Broadside(from, targets, radius)
	if #targets == 0 then
		return
	end
	local muzzle = from + LAUNCH
	for i = 1, 5 do
		local target = targets[(i - 1) % #targets + 1] + HIT + randomFlat() * rand(0, 2)
		local delay = (i - 1) * 0.13
		arc(muzzle, target, 9, V3(2, 2, 2), "Ball", C(35, 35, 45), Smooth, 0.4, delay, 0)
		puff(muzzle, C(225, 225, 230), 1, 4, 0.3, delay, 1.5, Smooth, 0.35)
		explosion(target, radius or 6, delay + 0.4)
	end
end

function specials.Thunderstorm(from, targets, radius)
	ring(from, C(150, 180, 255), 2, radius or 26, 0.7, 0, 0, Neon)
	for i = 1, count(6) do
		local pos = from + V3(rand(-9, 9), rand(18, 20), rand(-6, 6))
		emit(0, 1.1, "Ball", C(75, 70, 110), Smooth, function(p, a)
			local s = (3.5 + i % 3) * math.min(a * 5, 1)
			p.Size = V3(s, s, s)
			p.CFrame = CFrame.new(pos)
			p.Transparency = 0.45 + 0.55 * a ^ 3
		end)
	end
	for i, foot in targets do
		if i > 12 then
			break
		end
		local delay = 0.2 + (i - 1) * 0.045
		bolt(foot + V3(0, 19, 0), foot + HIT, 0.8, C(190, 225, 255), 0.25, delay)
		flash(foot + HIT, C(230, 240, 255), 5, 0.18, delay)
		ring(foot, C(150, 180, 255), 0.5, 3, 0.25, delay)
	end
end

function specials.Inferno(from, targets, radius)
	local r = radius or 24
	local origin = from + V3(0, 2, 0)
	local n = count(14)
	for wave = 0, 1 do
		for i = 1, n do
			local direction = flat((i + wave * 0.5) / n * math.pi * 2)
			fire(origin, origin + direction * r, wave * 0.3, 0.55, 5.5, wave == 0)
		end
	end
	ring(from, C(255, 110, 20), 2, r, 0.7, 0, 0, Neon)
	for i, foot in targets do
		if i > 8 then
			break
		end
		pillar(foot, C(255, 140, 30), 9, 3, 0.7, 0.25)
	end
end

local CHARGE = {
	GiantLoaf = C(255, 190, 80),
	BigCatch = C(80, 200, 255),
	QueensSwarm = C(255, 215, 40),
	AnvilDrop = C(255, 130, 40),
	BrambleWall = C(110, 220, 70),
	Broadside = C(255, 90, 60),
	Thunderstorm = C(170, 150, 255),
	Inferno = C(255, 100, 20),
}

local function charge(pos, color)
	pillar(pos, color, 18, 4, 0.6, 0)
	ring(pos, color, 7, 1, 0.3, 0)
	ring(pos, WHITE, 1, 8, 0.4, 0.2, 1, Neon)
	debris(pos + LAUNCH, color, 8, 0.8, 18, 0.6, 0, Neon)
end

function Effects.special(specialId, fromPos, targetPositions, radius)
	local play = specials[specialId]
	if play then
		charge(fromPos, CHARGE[specialId] or GOLD)
		play(fromPos, targetPositions or {}, radius)
	end
end

---------------------------------------------------------------------------
-- feedback
---------------------------------------------------------------------------

function Effects.death(position, color, isBoss)
	local s = isBoss and 2.5 or 1
	local center = position + HIT * s
	puff(center, color:Lerp(WHITE, 0.5), 1.5 * s, 4 * s, 0.3, 0, 1, Smooth, 0.25)
	debris(center, color, isBoss and 20 or 5, 0.65 * s, 14 * s ^ 0.5, 0.5)
	flash(center, WHITE, 3 * s, 0.14, 0)
	if isBoss then
		ring(position, GOLD, 2, 16, 0.6, 0)
		ring(position, color, 2, 11, 0.5, 0.15)
		debris(center, GOLD, 14, 0.9, 26, 0.8, 0.1, Neon)
		for i = 1, count(6) do
			puff(
				center + randomFlat() * rand(2, 5),
				color:Lerp(WHITE, 0.3),
				2,
				7,
				0.45,
				i * 0.08,
				3,
				Smooth,
				0.2
			)
		end
		flash(center, WHITE, 14, 0.3, 0)
		-- the big one goes off when the toppled model disappears
		puff(center, color:Lerp(WHITE, 0.4), 4, 18, 0.5, 1.2, 3, Smooth, 0.2)
		ring(position, WHITE, 2, 18, 0.5, 1.2)
		debris(center, GOLD, 16, 1, 30, 0.9, 1.2, Neon)
		pillar(position, GOLD, 26, 6, 0.8, 1.2)
	end
end

function Effects.leak(position)
	local red = C(255, 50, 60)
	flash(position + LAUNCH, red, 8, 0.3, 0)
	ring(position, red, 1, 9, 0.45, 0, 0, Neon)
	debris(position + LAUNCH, C(255, 120, 130), 8, 0.6, 16, 0.5, 0, Neon)
end

function Effects.evolve(position, height)
	local h = height or 6
	local land = 0.85 -- matches the pop in HeroView
	pillar(position, C(255, 220, 90), h * 3.2, h * 0.9, 1.5, 0)
	for i = 0, 2 do
		ring(position, GOLD, h * 1.1, h * 0.3, 0.35, i * 0.22, h * (0.2 + i * 0.3), Neon)
	end
	for i = 1, count(10) do
		local start = position + flat(i * math.pi / 5) * h * 0.8
		puff(start, i % 2 == 0 and GOLD or WHITE, 1.2, 0.4, 0.7, i * 0.07, h * 1.2, Neon)
	end
	ring(position, GOLD, h * 0.3, h * 1.6, 0.6, land, 0, Neon)
	ring(position, WHITE, h * 0.2, h * 1.1, 0.45, land + 0.08)
	flash(position + V3(0, h / 2, 0), C(255, 245, 190), h * 2.2, 0.35, land)
	debris(position + V3(0, h * 0.7, 0), GOLD, 20, 0.8, 30, 0.9, land, Neon)
	debris(position + V3(0, h * 0.7, 0), C(120, 220, 255), 8, 0.7, 24, 0.9, land, Neon)
end

function Effects.levelUp(position)
	local green = C(120, 255, 140)
	ring(position, green, 1.5, 4, 0.5, 0, 4, Neon)
	ring(position, GOLD, 1.5, 3.5, 0.5, 0.15, 5, Neon)
	for i = 1, count(6) do
		local start = position + flat(i * math.pi / 3) * 2.2
		puff(start, i % 2 == 0 and green or GOLD, 0.7, 0.3, 0.6, i * 0.04, 6, Neon)
	end
end

function Effects.place(position)
	ring(position, WHITE, 1, 4.5, 0.35, 0)
	for i = 1, count(6) do
		local out = flat(i * math.pi / 3)
		puff(position + out * 2.2 + V3(0, 0.4, 0), C(225, 205, 170), 0.8, 2.2, 0.4, 0, 1, Smooth, 0.25)
	end
end

local lastCoin
function Effects.coins(position, amount)
	local now = os.clock()
	local coin = lastCoin
	if coin and now - coin.at < 0.3 and (position - coin.position).Magnitude < 10 then
		coin.total += amount
		return
	end
	coin = { at = now, position = position, total = amount }
	lastCoin = coin
	local start = position + V3(rand(-0.8, 0.8), 3.5, 0)
	local shown, text
	emit(0, 0.85, "Text", GOLD, Smooth, function(p, a)
		if shown ~= coin.total then
			shown = coin.total
			text = "+" .. tostring(math.floor(shown))
		end
		p.CFrame = CFrame.new(start + V3(0, 3 * a, 0))
		-- a quick overshoot, bigger for a fat reward
		local size = (if shown >= 40 then 1.5 else 1) * (1 + math.sin(math.min(a * 5, 1) * math.pi) * 0.35)
		local gui = p.BillboardGui
		gui.Size = UDim2.fromOffset(74 * size, 24 * size)
		local label = gui.Label
		label.Text = text
		label.TextTransparency = math.clamp(a * 3 - 2, 0, 1)
		label.TextStrokeTransparency = label.TextTransparency
	end)
end

function Effects.setQuality(value)
	quality = value == "low" and "low" or "high"
end

return Effects
