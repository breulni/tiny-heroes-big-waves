local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(255, 208, 25), secondary = c(35, 105, 150), accent = c(235, 55, 55) },
}

function hero.build(k, form, p)
	local colors, shade = PartKit.colors, PartKit.shade
	local neon = Enum.Material.Neon
	local swing = k:chibi({ body = p.primary, boots = p.secondary })
	local inSwing = { parent = swing }

	-- bucket hat
	k:cyl(2.95, 0.2, v(0, 3.5, 0), p.primary)
	k:cyl(1.95, 0.8, v(0, 3.95, 0), shade(p.primary, -0.08))

	-- rod, line and float
	local reach = ({ 0, 0.25, 0.5, 0.8 })[form]
	local hand = v(1.08, 1.15, -0.4)
	local tip = v(2.1 + reach * 0.5, 3.8 + reach, -1.4)
	local bob = v(tip.X, 2.05, -1.55)
	k:rod(
		hand + v(-0.15, -0.5, 0.2),
		tip,
		form == 4 and 0.28 or 0.18,
		form == 4 and colors.gold or colors.wood,
		inSwing
	)
	k:rod(tip, bob, 0.07, colors.white, inSwing)
	k:ball(0.45 + form * 0.07, bob, p.accent, inSwing)
	k:diamond(
		0.34,
		0.12,
		bob + v(0, -0.45, 0),
		form == 4 and c(90, 240, 255) or colors.steel,
		{ parent = swing, material = form == 4 and neon or nil }
	)
	k:muzzle(tip)

	if form >= 2 then
		k:cyl(2, 0.22, v(0, 3.66, 0), p.accent)
	end
	if form == 2 or form == 3 then
		k:cyl(2.05, 0.35, v(0, 0.58, 0), p.primary)
		k:box(v(0.18, 1, 0.14), v(0, 1.1, -0.85), p.secondary)
	end
	if form >= 3 then
		-- the big catch on his back, tail up
		local fish = shade(p.secondary, 0.45)
		k:egg(v(1.1, 2.3, 0.8), v(-1.2, 2, 1.15), fish, { rot = v(0, 0, 25) })
		k:diamond(0.8, 0.22, v(-1.85, 3.3, 1.15), p.accent, { rot = v(0, 0, 25) })
		k:ball(0.3, v(-0.95, 1.35, 0.78), colors.eye)
	end
	if form == 4 then
		-- golden anchor in the other hand
		k:rod(v(-1.75, 0.35, -0.5), v(-1.75, 3.3, -0.5), 0.3, colors.gold)
		k:box(v(1.1, 0.26, 0.26), v(-1.75, 2.85, -0.5), colors.gold)
		for _, s in { -1, 1 } do
			k:box(v(0.95, 0.3, 0.3), v(-1.75 + 0.4 * s, 0.65, -0.5), colors.gold, { rot = v(0, 0, 35 * s) })
		end
		k:ball(0.5, v(-1.75, 3.55, -0.5), c(90, 240, 255), { material = neon })
		k:crown(v(0, 4.42, 0), 1.6, c(90, 240, 255))
		k:cape(p.secondary, c(90, 240, 255))
		k:aura(c(60, 210, 255))
	end
end

return hero
