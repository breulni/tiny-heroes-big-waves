local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(52, 70, 102), secondary = c(92, 58, 38), accent = c(196, 62, 28) },
}

local EMBER = c(255, 78, 8)
local TILT = v(0, 0, -20)

function hero.build(k, form, p)
	local colors = PartKit.colors
	local metal, neon = Enum.Material.Metal, Enum.Material.Neon
	local trim = ({ c(120, 126, 138), c(150, 160, 176), c(176, 188, 206), c(226, 170, 60) })[form]
	local swing = k:warrior({
		body = p.primary,
		trim = trim,
		boots = c(44, 40, 46),
		hands = p.secondary,
		skin = c(214, 150, 112),
		brow = p.accent,
	})

	-- split leather apron and a buckled belt
	k:box(v(1.5, 0.26, 1), v(0, 1.52, 0), colors.iron, { material = metal })
	k:box(v(0.44, 0.4, 0.16), v(0, 1.52, -0.52), trim, { material = metal })
	for _, s in { -1, 1 } do
		k:box(v(0.62, 1.05, 0.14), v(0.36 * s, 0.98, -0.52), p.secondary, { rot = v(8, 0, 5 * s) })
	end

	-- swept back hair, braid and a forge visor on the brow
	k:egg(v(1.46, 0.95, 1.5), v(0, 4.2, 0.12), p.accent)
	k:egg(v(1.2, 1.3, 0.8), v(0, 3.75, 0.46), p.accent)
	k:rod(v(0, 3.9, 0.75), v(0, 2.5, 1), 0.42, p.accent)
	k:box(v(1.36, 0.26, 0.3), v(0, 4.12, -0.56), colors.iron, { material = metal, rot = v(14, 0, 0) })
	k:box(v(0.96, 0.12, 0.12), v(0, 4.13, -0.72), EMBER, { material = neon, rot = v(14, 0, 0) })

	-- the war hammer: a block of steel with a hot core
	local size = ({ 1, 1.1, 1.2, 1.34 })[form]
	local head = v(2.35 + (size - 1) * 1.6, 3.3 + (size - 1) * 0.5, -0.45)
	k:rod(v(0.95, 0.55, -0.5), head, 0.26 * size, c(70, 48, 36), { parent = swing })
	k:box(v(1.75, 0.95, 0.95) * size, head, c(86, 92, 106), { parent = swing, rot = TILT, material = metal })
	for _, s in { -1, 1 } do
		local side = CFrame.Angles(0, 0, math.rad(TILT.Z)).RightVector * (0.86 * size * s)
		k:box(v(0.3, 1.12, 1.12) * size, head + side, trim, { parent = swing, rot = TILT, material = metal })
	end
	k:muzzle(head + v(0, 0, -0.6 * size))

	if form >= 2 then
		k:box(v(0.34, 1.02, 1.02) * size, head, EMBER, { parent = swing, rot = TILT, material = neon })
		k:box(v(1.1, 0.62, 0.16), v(0, 2.6, -0.62), trim, { material = metal })
	end
	if form >= 3 then
		k:diamond(0.4, 0.12, v(0, 2.6, -0.72), EMBER, { material = neon })
		for _, s in { -1, 1 } do
			local arm = if s == 1 then swing else k.model
			k:diamond(0.6, 0.24, v(1.45 * s, 3.4, 0), trim, { parent = arm, material = metal })
		end
	end
	if form == 4 then
		-- horned helm and a burning cape instead of a toy crown
		for _, s in { -1, 1 } do
			k:rod(v(0.6 * s, 4.25, -0.2), v(1.0 * s, 4.55, -0.35), 0.34, trim, { material = metal })
			k:rod(v(0.98 * s, 4.5, -0.34), v(1.0 * s, 4.95, -0.5), 0.2, EMBER, { material = neon })
		end
		k:box(v(2.1, 2.7, 0.16), v(0, 1.85, 0.95), c(120, 24, 24), { rot = v(-12, 0, 0) })
		k:box(v(2.14, 0.16, 0.2), v(0, 0.55, 1.23), EMBER, { rot = v(-12, 0, 0), material = neon })
		k:aura(EMBER)
	end
end

return hero
