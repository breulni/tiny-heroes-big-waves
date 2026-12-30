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

-- Fixed landmarks use the same rules; a spot that is not free is skipped with a warning.
function Scatter.landmark(ctx, x, z, radius, height, make)
	if not ctx.layout:isFree(x, z, radius, height) then
		warn(`landmark at {x},{z} does not fit`)
		return
	end
	ctx.layout:reserve(x, z, radius)
	make(x, z)
end

-- Flat colour variation in the ground. It lies below the path and pads, so it may run under them.
function Scatter.patches(ctx, color, material, spots)
	for i, spot in spots do
		local part = Props.drum(
			ctx.ground,
			CFrame.identity,
			spot[1],
			-0.045 + i * 0.003,
			spot[2],
			spot[3],
			0.1,
			color,
			material
		)
		part.CastShadow = false
	end
end

return Scatter
