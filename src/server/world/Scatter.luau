-- Seeded scatter of small scenery into whatever space the layout still allows.
local Props = require(script.Parent.Props)

local Scatter = {}

-- area = { minX, maxX, minZ, maxZ }; spec = { count, radius, height, gap, make(x, z, rng) }
function Scatter.run(ctx, area, spec)
	local rng, layout = ctx.rng, ctx.layout
	local placed = 0
	for _ = 1, spec.count * 30 do
		if
			placed >= spec.count
			or ctx.countParts(ctx.parent) + ctx.countParts(ctx.ground) >= ctx.budget - 12
		then
			break
		end
		local x = rng:NextNumber(area[1], area[2])
		local z = rng:NextNumber(area[3], area[4])
		if layout:isFree(x, z, spec.radius, spec.height) then
			layout:reserve(x, z, spec.radius + (spec.gap or 0))
			spec.make(x, z, rng)
			placed += 1
		end
	end
	return placed
end

-- The wanted spot, or the closest free one within reach.
local function near(layout, x, z, radius, height)
	for distance = 0, 9, 1.5 do
		local tries = if distance == 0 then 1 else 12
		for i = 1, tries do
			local angle = i / tries * math.pi * 2
			local px, pz = x + math.cos(angle) * distance, z + math.sin(angle) * distance
			if layout:isFree(px, pz, radius, height) then
				return px, pz
			end
		end
	end
	return nil
end

-- Fixed landmarks use the same rules; one that fits nowhere near its spot is skipped with a warning.
-- make(x, z) gets the spot that was used.
function Scatter.landmark(ctx, x, z, radius, height, make)
	local px, pz = near(ctx.layout, x, z, radius, height)
	if not px then
		warn(`landmark at {x},{z} does not fit`)
		return
	end
	ctx.layout:reserve(px, pz, radius)
	make(px, pz)
end

-- Flat colour variation in the ground. It lies below the path and pads, so it may run under them.
function Scatter.patches(ctx, color, material, spots)
	for i, spot in spots do
		local part = Props.drum(
			ctx.ground,
			CFrame.identity,
			spot[1],
			-0.045 + (i % 14) * 0.0025,
			spot[2],
			spot[3],
			0.1,
			color,
			material
		)
		part.CastShadow = false
	end
end

-- A raised shelf outside the playfield, to give the edge of the diorama some height. dress(y) fills the top.
function Scatter.terrace(ctx, x, z, diameter, height, top, side, material, dress)
	ctx.layout:reserve(x, z, diameter / 2)
	local flat = CFrame.identity
	local cliff =
		Props.drum(ctx.ground, flat, x, height / 2 - 0.3, z, diameter, height, side, Enum.Material.Slate)
	cliff.CastShadow = false
	Props.drum(ctx.ground, flat, x, height - 0.25, z, diameter + 1.2, 0.5, top, material).CastShadow = false
	if dress then
		dress(height)
	end
end

-- Grass, reeds or dry sprigs that break up flat ground.
function Scatter.tufts(ctx, area, count, color)
	Scatter.run(ctx, area, {
		count = count,
		radius = 0.8,
		gap = 1.5,
		make = function(x, z, rng)
			Props.tuft(ctx.parent, x, z, rng:NextInteger(0, 359), rng:NextNumber(0.8, 1.5), color)
		end,
	})
end

return Scatter
