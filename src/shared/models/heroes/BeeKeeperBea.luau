local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(255, 155, 20), secondary = c(255, 228, 150), accent = c(255, 225, 40) },
}

local DARK = c(55, 38, 32)
local HONEY = c(215, 140, 45)

local function bee(k, pos, color, winged, parent)
	local opts = { parent = parent }
	k:egg(v(0.75, 0.65, 0.85), pos, color, opts)
	k:cyl(0.68, 0.2, pos + v(0, 0, 0.04), DARK, { parent = parent, rot = v(90, 0, 0) })
	if winged then
		k:egg(
			v(0.8, 0.1, 0.36),
			pos + v(0, 0.32, 0.05),
			PartKit.colors.white,
			{ parent = parent, transparency = 0.2 }
		)
	end
end

function hero.build(k, form, p)
	local colors = PartKit.colors
	local neon = Enum.Material.Neon
	local swing = k:chibi({ body = p.primary, boots = DARK, hands = p.secondary })
	local inSwing = { parent = swing }

	k:cyl(1.76, 0.36, v(0, 0.98, 0), DARK)

	-- veil hat
	k:cyl(3, 0.18, v(0, 3.55, 0), p.secondary)
	k:egg(v(2, 1.25, 2), v(0, 3.7, 0), p.primary)

	-- netting all round, thin enough to keep the eyes readable
	k:cyl(2.75, 1.5, v(0, 2.8, 0), DARK, { transparency = 0.8 })

	-- hive backpack
	k:egg(v(2.9, 1.1, 1.8), v(0, 1.35, 1.15), HONEY)

	bee(k, v(1.55, 2.05, -0.75), p.accent, form >= 2, swing)
	k:muzzle(v(1.3, 1.7, -0.9))

	if form == 2 or form == 3 then
		k:egg(v(2.4, 1, 1.6), v(0, 2.05, 1.25), PartKit.shade(HONEY, 0.15))
	end
	if form >= 2 then
		bee(k, v(-1.7, 3, -0.3), p.accent, true)
	end
	if form >= 3 then
		-- honey dipper
		k:rod(v(1.08, 0.5, -0.4), v(1.45, 3, -0.6), 0.2, colors.wood, inSwing)
		k:egg(
			v(0.75, 1, 0.75),
			v(1.5, 3.3, -0.62),
			form == 4 and c(255, 190, 30) or HONEY,
			{ parent = swing, material = form == 4 and neon or nil }
		)
		k:muzzle(v(1.5, 3.3, -0.9))
	end
	if form == 3 then
		k:egg(v(1.7, 0.9, 1.3), v(0, 2.7, 1.35), HONEY)
		bee(k, v(1.9, 3.9, 0.1), p.accent, false)
	end
	if form == 4 then
		-- queen wings
		for _, s in { -1, 1 } do
			k:egg(
				v(2.3, 1.3, 0.14),
				v(1.75 * s, 2.55, 1.1),
				c(200, 240, 255),
				{ rot = v(0, 0, 30 * s), material = neon, transparency = 0.35 }
			)
			k:egg(
				v(1.6, 0.85, 0.14),
				v(1.6 * s, 1.35, 1.1),
				c(200, 240, 255),
				{ rot = v(0, 0, -20 * s), material = neon, transparency = 0.35 }
			)
		end
		k:crown(v(0, 4.38, 0), 1.4, c(255, 80, 160))
		k:aura(c(255, 200, 30))
	end
end

return hero
