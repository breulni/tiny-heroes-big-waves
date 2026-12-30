-- Sealed gates: they crack and leak light two waves before they open, then blow up.
-- The arena is reused for a new run, so a broken seal is only taken out of sight and put back later.
local Effects = require(script.Parent.Effects)
local Bursts = require(script.Parent.Bursts)
local Fx = require(script.Parent.Fx)
local ScreenFlash = require(script.Parent.ScreenFlash)
local Shake = require(script.Parent.Shake)

local Gates = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local GLOW, STONE = C(255, 110, 40), C(70, 64, 72)

local arena: Instance? = nil
local seals = {} -- [path] = { model, home, leaks, broken }

local function calm(seal)
	for _, item in seal.leaks do
		item:Destroy()
	end
	seal.leaks = {}
end

-- Finds the arena of this run by name and place, then its seals.
local function find(run)
	local best, distance = nil, 60
	for _, child in workspace:GetChildren() do
		if child.Name == "Arena_" .. run.mapId and child:IsA("Model") then
			local away = (child:GetPivot().Position - run.origin).Magnitude
			if away < distance then
				best, distance = child, away
			end
		end
	end
	arena = best
	for _, item in if best then best:GetDescendants() else {} do
		local path = item.Name == "Seal" and item:IsA("Model") and item:GetAttribute("Path")
		if path then
			seals[path] = { model = item, home = item.Parent, leaks = {}, broken = false }
		end
	end
end

local function ready(run)
	if not arena or not arena.Parent or next(seals) == nil then
		seals = {}
		find(run)
	end
end

local function hide(seal)
	calm(seal)
	seal.broken = true
	seal.model.Parent = nil
end

function Gates.reset()
	for _, seal in seals do
		calm(seal)
		if seal.broken and seal.home and seal.home.Parent then
			seal.model.Parent = seal.home
		end
	end
	seals, arena = {}, nil
end

-- For someone who joins late, or when a gate event got lost.
function Gates.sync(run)
	if not run.openPaths then
		return
	end
	ready(run)
	for path, seal in seals do
		if not seal.broken and table.find(run.openPaths, path) then
			hide(seal)
		end
	end
end

-- Where a gate stands and which way its road goes.
local function place(run, map, path)
	local points = map.paths[path]
	local from = run.origin + V3(points[1][1], 0, points[1][2])
	local to = run.origin + V3(points[2][1], 0, points[2][2])
	return CFrame.lookAt(from, to)
end

function Gates.position(run, map, path): Vector3
	return place(run, map, path).Position
end

function Gates.warn(run, map, path)
	ready(run)
	local frame = place(run, map, path)
	Shake.add(0.5, 1.4)
	Bursts.at("dust", frame.Position, nil, 2, 12)
	Bursts.at("sparks", frame.Position + V3(0, 5, 0), GLOW, 1.6, 14, frame.LookVector)
	Fx.debris(frame.Position + V3(0, 6, 0), STONE, 5, 0.9, 8, 0.8)
	Fx.cracks(frame.Position + frame.LookVector * 3, 8, GLOW, 3, 0, 6)
	local seal = seals[path]
	if not seal or seal.broken or #seal.leaks > 0 then
		return
	end
	-- light through the cracks until it breaks
	local host = Instance.new("Attachment")
	host.Parent = workspace.Terrain
	host.WorldPosition = frame.Position + V3(0, 4, 0)
	Bursts.loop("glow", host, GLOW, 2, 1.4)
	Bursts.loop("haze", host, GLOW, 2.6, 0.7)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = GLOW, 22, 3, false
	light.Parent = host
	seal.leaks = { host }
end

local FLIGHT = 1.5
function Gates.open(run, map, path)
	ready(run)
	local frame = place(run, map, path)
	local middle = frame.Position + V3(0, 5, 0)
	local seal = seals[path]
	if seal and not seal.broken then
		hide(seal)
	end
	ScreenFlash.show(C(255, 205, 160), 0.8, 0.35)
	Shake.add(1.2, 1)
	Fx.explosion(middle, 11, nil, false)
	Bursts.at("ring", frame.Position + V3(0, 0.6, 0), GLOW, 22)
	Bursts.at("dust", frame.Position, nil, 4, 20)
	Bursts.at("smoke", middle, nil, 4, 6)
	Bursts.at("embers", middle, GLOW, 2, 24)
	-- the stones fly down the road
	for _ = 1, Effects.count(16) do
		local start = middle + frame.RightVector * Fx.rand(-4, 4) + V3(0, Fx.rand(-3, 3), 0)
		local velocity = frame.LookVector * Fx.rand(8, 34)
			+ frame.RightVector * Fx.rand(-14, 14)
			+ V3(0, Fx.rand(8, 26), 0)
		local size = V3(Fx.rand(0.9, 2.6), Fx.rand(0.9, 2.2), Fx.rand(0.8, 1.6))
		local spin = Fx.rand(-7, 7)
		Effects.emit(0, FLIGHT, "Block", STONE, Enum.Material.Slate, function(p, a)
			local t = a * FLIGHT
			local slide = math.min(t, 1)
			local x, z = start.X + velocity.X * slide, start.Z + velocity.Z * slide
			p.Size = size * math.max(0.05, 1 - math.max(0, a - 0.75) * 4)
			p.CFrame = CFrame.new(x, math.max(start.Y + velocity.Y * slide - 34 * t * t, 0.6), z)
				* CFrame.Angles(spin * slide, spin, 0)
			p.Transparency = 0
		end)
	end
end

return Gates
