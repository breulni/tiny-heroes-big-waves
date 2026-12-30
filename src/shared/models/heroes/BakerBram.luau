local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(225, 65, 55), secondary = c(252, 248, 238), accent = c(230, 155, 55) },
}

function hero.build(k, form, p)
	local colors, shade = PartKit.colors, PartKit.shade
	local swing = k:chibi({ body = p.primary, boots = c(90, 60, 45) })
	local inSwing = { parent = swing }

	k:box(v(1.3, 1.05, 0.22), v(0, 0.98, -0.82), p.secondary)

	-- chef hat, taller every form
	local tall = 0.7 + form * 0.1
	k:cyl(1.55, tall, v(0, 3.65 + tall / 2, 0.05), p.secondary)
	k:egg(v(2.25, 1.15, 2.25), v(0, 3.85 + tall, 0.05), p.secondary)

	-- loaf
	local size = ({ 1, 1.15, 1.35, 1.6 })[form]
	local loaf = v(1.05 + size * 0.45, 1.55 - (size - 1) * 0.4, -0.6)
	local glow = form == 4 and { parent = swing, material = Enum.Material.Neon } or inSwing
	k:egg(v(1.5, 0.95, 1.05) * size, loaf, p.accent, inSwing)
	k:box(
		v(0.16, 0.12, 0.7) * size,
		loaf + v(-0.1, 0.46, -0.02) * size,
		c(255, 225, 150),
		{ parent = swing, rot = v(0, 35, 0), material = glow.material }
	)
	k:muzzle(loaf)

	if form >= 2 then
		k:egg(v(1.05, 0.28, 0.25), v(0, 2.22, -1.12), c(120, 70, 40))
		k:box(
			v(0.16, 0.12, 0.6) * size,
			loaf + v(0.38, 0.4, -0.02) * size,
			c(255, 225, 150),
			{ parent = swing, rot = v(0, 35, -20), material = glow.material }
		)
		k:cyl(1.78, 0.26, v(0, 1.66, 0), p.accent)
	end
	if form >= 3 then
		-- two baguettes crossed on his back
		for _, s in { -1, 1 } do
			k:rod(v(-0.9 * s, 0.7, 1.05), v(1.7 * s, 3.9, 1.05), 0.55, shade(p.accent, 0.15))
		end
		k:box(v(1.5, 0.24, 0.3), v(0, 1.3, -0.82), p.primary)
	end
	if form == 4 then
		-- toast shield
		k:box(v(0.35, 1.5, 1.6), v(-1.6, 1.4, -0.4), c(255, 220, 140))
		k:cyl(1.6, 0.36, v(-1.6, 2.15, -0.4), p.accent, { rot = v(0, 0, 90) })
		k:box(
			v(0.4, 0.5, 0.5),
			v(-1.66, 1.45, -0.4),
			c(255, 210, 40),
			{ material = Enum.Material.Neon, rot = v(45, 0, 0) }
		)
		k:crown(v(0, 3.95, 0.05), 1.85, c(255, 90, 60))
		k:cape(p.primary, colors.gold)
		k:aura(c(255, 180, 50))
	end
end

return hero
