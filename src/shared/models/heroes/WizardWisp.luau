local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(125, 65, 220), secondary = c(65, 35, 125), accent = c(75, 235, 255) },
}

function hero.build(k, form, p)
	local colors = PartKit.colors
	local neon = Enum.Material.Neon
	local glow = { material = neon }

	-- floating robe
	k:cyl(2.3, 0.5, v(0, 0.75, 0), p.secondary)
	k:cyl(1.85, 0.6, v(0, 1.25, 0), p.primary)
	k:cyl(1.45, 0.6, v(0, 1.8, 0), p.primary)

	-- hood with a dark face and glowing eyes
	k:ball(2.4, v(0, 2.9, 0.05), p.primary)
	k:egg(v(1.7, 1.55, 0.7), v(0, 2.75, -0.92), c(25, 15, 45))
	for _, x in { -0.34, 0.34 } do
		k:egg(v(0.34, 0.5, 0.18), v(x, 2.8, -1.26), p.accent, glow)
	end

	-- bent pointed tip
	k:egg(v(1.2, 1.5, 1.2), v(0, 4.15, 0.25), p.primary, { rot = v(20, 0, 0) })
	k:egg(v(0.65, 1.8, 0.65), v(0, 4.95, 0.85), p.secondary, { rot = v(55, 0, 0) })

	k:ball(0.6, v(-1.2, 1.6, -0.3), p.secondary)
	local swing = k:swing(v(0.75, 2, 0))
	local inSwing = { parent = swing }
	k:ball(0.6, v(1.2, 1.6, -0.35), p.secondary, inSwing)
	local size = ({ 0.8, 0.95, 1.1, 1.5 })[form]
	local orb = v(1.55, 2.4 + size * 0.3, -0.65)
	k:ball(size, orb, p.accent, { parent = swing, material = neon })
	k:muzzle(orb)

	if form >= 2 then
		k:cyl(2.38, 0.18, v(0, 0.56, 0), p.accent, glow)
		k:cyl(1.9, 0.18, v(0, 1.55, 0), colors.gold)
		k:diamond(0.42, 0.16, v(0, 3.95, -0.6), colors.gold, { rot = v(20, 0, 0) })
	end
	if form >= 3 then
		-- orbiting sparks and a high collar
		for _, s in { -1, 1 } do
			k:egg(v(0.5, 1.7, 1), v(0.95 * s, 2.15, 0.5), p.secondary, { rot = v(0, 0, -35 * s) })
			k:diamond(0.45, 0.45, v(1.75 * s, 3.9, 0.3), p.accent, glow)
		end
		k:diamond(0.4, 0.4, v(-1.8, 2, -0.6), p.accent, glow)
	end
	if form == 3 then
		k:ball(0.4, v(0, 1.95, -0.85), colors.gold)
	end
	if form == 4 then
		-- lightning wings and a storm ring around the orb
		for _, s in { -1, 1 } do
			local bolt = { rot = v(0, 0, 0), material = neon }
			local a, b, d, e =
				v(0.8 * s, 2.2, 0.9), v(1.9 * s, 3.9, 0.9), v(1.75 * s, 2.7, 0.9), v(2.8 * s, 4.4, 0.9)
			k:rod(a, b, 0.34, p.accent, bolt)
			k:rod(b, d, 0.28, p.accent, bolt)
			k:rod(d, e, 0.22, p.accent, bolt)
		end
		k:cyl(
			2.3,
			0.1,
			orb,
			colors.white,
			{ parent = swing, rot = v(20, 0, 25), material = neon, transparency = 0.45 }
		)
		k:crown(v(0, 4.2, -0.05), 1.7, p.accent)
		k:aura(p.accent)
	end
end

return hero
