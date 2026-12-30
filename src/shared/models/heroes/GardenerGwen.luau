local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(55, 170, 60), secondary = c(130, 85, 50), accent = c(255, 90, 170) },
}

local CAN = c(70, 170, 225)

local function flower(k, pos, petals, size)
	k:diamond(size, 0.16, pos, petals)
	k:ball(size * 0.55, pos + v(0, 0, -0.08), c(255, 225, 60))
end

function hero.build(k, form, p)
	local colors, shade = PartKit.colors, PartKit.shade
	local neon = Enum.Material.Neon
	local leaf = shade(p.primary, 0.3)
	local swing = k:chibi({ body = p.primary, boots = p.secondary })
	local inSwing = { parent = swing }

	-- leaf hair with a sprout on top
	k:egg(v(2.75, 1.6, 2.6), v(0, 3.4, 0.3), shade(p.primary, -0.15))
	k:egg(v(1.3, 0.45, 0.7), v(-0.55, 4.45, 0.2), leaf, { rot = v(0, 0, -35) })
	k:egg(v(1.3, 0.45, 0.7), v(0.55, 4.45, 0.2), leaf, { rot = v(0, 0, 35) })
	k:ball(0.75, v(-0.95, 3.55, -0.75), p.accent)

	-- watering can
	k:cyl(0.95, 0.85, v(1.4, 1.15, -0.7), CAN, inSwing)
	k:rod(v(1.45, 1, -1.05), v(1.65, 1.8, -1.85), 0.24, CAN, inSwing)
	k:muzzle(v(1.65, 1.8, -1.9))

	if form >= 2 then
		k:cyl(2.2, 0.4, v(0, 0.62, 0), leaf)
		k:rod(v(1.4, 1.5, -0.35), v(1.4, 1.95, -0.9), 0.16, colors.steel, inSwing)
		k:cyl(0.4, 0.2, v(1.66, 1.83, -1.9), colors.steel, { parent = swing, rot = v(-45, 0, 0) })
		if form < 4 then
			flower(k, v(0.95, 3.85, -0.75), p.accent, 0.55)
		end
	end
	if form == 3 then
		-- thorny vines curling up beside her
		for _, s in { -1, 1 } do
			k:rod(v(0.6 * s, 0.15, 0.9), v(1.9 * s, 1.5, 0.6), 0.34, p.secondary)
			k:rod(v(1.9 * s, 1.5, 0.6), v(1.55 * s, 3.3, 0.5), 0.28, p.secondary)
			flower(k, v(1.55 * s, 3.4, 0.35), p.accent, 0.65)
		end
	end
	if form == 4 then
		-- wooden antlers, leaf mantle and a glowing forest heart
		for _, s in { -1, 1 } do
			k:rod(v(0.6 * s, 3.9, 0.3), v(1.75 * s, 5.2, 0.4), 0.3, p.secondary)
			k:ball(0.45, v(1.8 * s, 5.3, 0.4), p.accent, { material = neon })
			k:egg(v(2.1, 1, 0.2), v(1.45 * s, 2.15, 1.15), leaf, { rot = v(0, 0, 32 * s) })
		end
		k:diamond(0.55, 0.2, v(0, 1.3, -0.9), c(130, 255, 120), { material = neon })
		k:crown(v(0, 4.28, 0.05), 1.3, c(130, 255, 120))
		k:aura(c(110, 255, 90))
	end
end

return hero
