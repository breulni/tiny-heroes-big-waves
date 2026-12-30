local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(65, 105, 165), secondary = c(125, 75, 45), accent = c(240, 80, 30) },
}

function hero.build(k, form, p)
	local colors = PartKit.colors
	local neon = Enum.Material.Neon
	local swing = k:chibi({ body = p.primary, boots = colors.iron, hands = p.secondary })
	local inSwing = { parent = swing }

	k:box(v(1.35, 1.15, 0.22), v(0, 0.98, -0.82), p.secondary)

	-- red hair and goggles pushed up
	k:egg(v(2.6, 1.7, 2.4), v(0, 3.3, 0.3), p.accent)
	for _, x in { -0.45, 0.45 } do
		k:tube(0.72, 0.35, v(x, 3.38, -0.95), c(110, 230, 255), { rot = v(20, 0, 0) })
	end

	-- the hammer
	local size = ({ 1, 1.15, 1.32, 1.6 })[form]
	local head = v(1.85 + (size - 1) * 1.2, 3.15 + (size - 1) * 0.8, -0.3)
	k:rod(v(1.05, 0.7, -0.4), head, 0.26 * size, colors.wood, inSwing)
	k:box(
		v(1.55, 1.05, 1.05) * size,
		head,
		form == 4 and colors.iron or colors.steel,
		{ parent = swing, rot = v(0, 0, -22) }
	)
	k:muzzle(head + v(0, 0, -0.6 * size))

	if form >= 2 then
		k:ball(1.1, v(0, 4.2, 0.45), p.accent)
		k:box(v(1.75, 0.2, 0.2), v(0, 3.38, -0.92), colors.iron, { rot = v(20, 0, 0) })
		k:box(
			v(0.28, 1.15, 1.15) * size,
			head,
			form == 4 and c(255, 140, 20) or colors.gold,
			{ parent = swing, rot = v(0, 0, -22), material = form == 4 and neon or nil }
		)
	end
	if form >= 3 then
		for _, s in { -1, 1 } do
			k:egg(v(1.15, 0.85, 1.15), v(1.05 * s, 1.75, 0), colors.steel)
		end
	end
	if form == 3 then
		k:cyl(1.82, 0.3, v(0, 0.75, 0), colors.iron)
		k:box(v(0.5, 0.36, 0.14), v(0, 0.75, -0.95), colors.gold)
	end
	if form == 4 then
		-- glowing striking faces and horned pauldrons
		for _, s in { -1, 1 } do
			local side = CFrame.Angles(0, 0, math.rad(-22)).RightVector * (0.8 * size * s)
			k:box(
				v(0.16, 0.8, 0.8) * size,
				head + side,
				c(255, 110, 20),
				{ parent = swing, rot = v(0, 0, -22), material = neon }
			)
			k:diamond(0.55, 0.25, v(1.45 * s, 2.2, 0), colors.gold)
		end
		k:crown(v(0, 4.25, -0.1), 1.6, c(255, 110, 20))
		k:cape(c(190, 40, 40), colors.gold)
		k:aura(c(255, 110, 20))
	end
end

return hero
