local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(195, 35, 50), secondary = c(38, 36, 52), accent = c(255, 190, 45) },
}

function hero.build(k, form, p)
	local colors = PartKit.colors
	local neon = Enum.Material.Neon
	local body = k:chibi({ body = p.primary, boots = p.secondary, patch = colors.eye })
	-- the cannon swings, not the arm
	body.Name = "Arm"

	-- eyepatch strap
	k:cyl(2.34, 0.13, v(0, 2.9, 0), colors.eye, { rot = v(0, 0, -17) })

	-- tricorn: crown plus three upturned flaps, one side facing back
	k:egg(v(1.8, 1.7, 1.8), v(0, 3.85, 0), p.secondary)
	for _, turn in { 0, 120, 240 } do
		local out = CFrame.Angles(0, math.rad(turn), 0)
		local cf = CFrame.new(0, 3.75, 0) * out * CFrame.new(0, 0, 0.9) * CFrame.Angles(math.rad(28), 0, 0)
		k:part("Part", nil, v(2.8, 0.85, 0.22), cf, p.secondary)
	end

	-- cannon
	local size = ({ 1, 1.1, 1.18, 1.3 })[form]
	local breech = v(1.45 + (size - 1) * 2.2, 0.9 * size, -0.8)
	local swing = k:swing(breech)
	swing.Name = "Swing"
	local barrel = form == 4 and colors.gold or colors.iron
	local mid = breech + v(0, 0.05, -0.65 * size)
	k:tube(1.05 * size, 1.9 * size, mid, barrel, { parent = swing })
	if form >= 2 then
		k:ball(1.05 * size, breech + v(0, 0.05, 0.3 * size), barrel, { parent = swing })
	end
	for _, s in { -1, 1 } do
		k:cyl(
			0.95 * size,
			0.24,
			v(breech.X + 0.6 * size * s, 0.48 * size, -1),
			colors.wood,
			{ rot = v(0, 0, 90) }
		)
	end
	local mouth = mid + v(0, 0, -0.95 * size)
	k:muzzle(mouth + v(0, 0, -0.3))

	if form >= 2 then
		k:tube(
			1.3 * size,
			0.22 * size,
			mouth + v(0, 0, 0.22 * size),
			form == 4 and c(255, 120, 30) or p.accent,
			{ parent = swing, material = form == 4 and neon or nil }
		)
	end
	if form == 2 or form == 3 then
		k:cyl(1.78, 0.3, v(0, 0.85, 0), p.secondary)
		k:box(v(0.5, 0.4, 0.14), v(0, 0.85, -0.93), p.accent)
		-- feather
		k:egg(v(0.42, 1.5, 0.2), v(-0.85, 4.75, 0.2), colors.white, { rot = v(0, 0, 30) })
	end
	if form >= 3 then
		-- parrot on the free shoulder
		k:egg(v(0.8, 1, 0.8), v(-1.5, 2.05, 0), c(40, 190, 90))
		k:ball(0.62, v(-1.55, 2.7, -0.1), c(240, 60, 50))
		k:diamond(0.26, 0.2, v(-1.55, 2.62, -0.45), p.accent)
		k:ball(0.14, v(-1.42, 2.8, -0.37), colors.eye)
	end
	if form == 3 then
		k:diamond(0.6, 0.2, v(0, 3.85, -1.15), p.accent)
	end
	if form == 4 then
		-- second barrel on top and a treasure glow
		k:tube(0.55 * size, 1.4 * size, mid + v(0, 0.66 * size, 0.1), colors.iron, { parent = swing })
		k:tube(
			0.68 * size,
			0.22 * size,
			mid + v(0, 0.66 * size, -0.7 * size + 0.1),
			c(255, 120, 30),
			{ parent = swing, material = neon }
		)
		k:crown(v(0, 4.6, 0), 1.45, c(90, 255, 200))
		k:cape(p.primary, p.accent)
		k:aura(c(255, 190, 45))
	end
end

return hero
