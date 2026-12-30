local PartKit = require(script.Parent.Parent.PartKit)

local c, v = Color3.fromRGB, Vector3.new

local hero = {
	palette = { primary = c(255, 115, 30), secondary = c(255, 228, 165), accent = c(25, 185, 170) },
}

local SHELL = c(250, 245, 230)

local function face(k, head, size, color, eyeColor, parent)
	local colors = PartKit.colors
	for _, s in { -1, 1 } do
		k:egg(v(0.42, 0.6, 0.24) * size, head + v(0.5 * s, 0.22, -1.05) * size, eyeColor, { parent = parent })
		k:egg(
			v(0.17, 0.2, 0.09) * size,
			head + v(0.5 * s - 0.07, 0.38, -1.17) * size,
			colors.white,
			{ parent = parent }
		)
		k:ball(0.16 * size, head + v(0.25 * s, -0.22, -1.7) * size, color, { parent = parent })
	end
end

-- forms 1 to 3: a chubby pup sitting upright
local function pup(k, form, p)
	local colors, shade = PartKit.colors, PartKit.shade
	k:egg(v(2.1, 1.9, 1.9), v(0, 1.2, 0.15), p.primary)
	k:egg(v(1.4, 1.45, 0.6), v(0, 1.12, -0.68), p.secondary)
	for _, s in { -1, 1 } do
		k:egg(v(0.85, 0.6, 1.15), v(0.72 * s, 0.3, -0.45), p.primary)
		k:egg(v(1.3, 0.95, 0.2), v(1.4 * s, 1.85, 0.7), p.accent, { rot = v(0, -20 * s, 35 * s) })
	end
	k:rod(v(0, 0.7, 0.8), v(0.95, 0.45, 2), 0.6, p.primary)
	if form > 1 then
		k:diamond(0.65, 0.3, v(1.1, 0.5, 2.2), p.accent, { rot = v(0, 40, 0) })
	end

	local swing = k:swing(v(0, 1.95, 0))
	local inSwing = { parent = swing }
	local head = v(0, 2.85, -0.1)
	k:ball(2.3, head, p.primary, inSwing)
	k:egg(v(1.45, 0.9, 1.15), head + v(0, -0.45, -1.05), shade(p.primary, 0.2), inSwing)
	face(k, head, 1, colors.eye, colors.eye, swing)
	k:muzzle(head + v(0, -0.55, -1.75))

	if form == 1 then
		-- still wearing a piece of egg shell
		k:egg(v(2.25, 1.15, 2.25), head + v(0.05, 0.85, 0.1), SHELL, { parent = swing, rot = v(0, 0, -9) })
		k:diamond(0.6, 0.25, head + v(0.1, 0.75, -0.95), SHELL, inSwing)
		return
	end
	for _, s in { -1, 1 } do
		k:rod(head + v(0.55 * s, 0.85, 0.1), head + v(0.95 * s, 1.75, 0.45), 0.34, p.secondary, inSwing)
		k:egg(v(0.6, 0.6, 0.8), v(0.95 * s, 1.35, -0.55), p.primary)
	end
	k:diamond(0.55, 0.25, head + v(0, 1.2, 0.35), p.accent, { parent = swing, rot = v(0, 90, 0) })
	if form == 3 then
		for _, s in { -1, 1 } do
			k:egg(
				v(1.6, 1.1, 0.18),
				v(2.1 * s, 2.55, 0.85),
				shade(p.accent, 0.25),
				{ rot = v(0, -20 * s, 40 * s) }
			)
			k:diamond(
				0.4,
				0.2,
				head + v(1.12 * s, -0.1, 0.1),
				p.accent,
				{ parent = swing, rot = v(0, 90, 0) }
			)
		end
		k:diamond(0.7, 0.25, v(0, 2.05, 1.05), p.accent, { rot = v(0, 90, 0) })
		k:diamond(0.55, 0.25, v(0, 1.25, 1.2), p.accent, { rot = v(0, 90, 0) })
		k:egg(
			v(0.7, 0.45, 0.4),
			head + v(0, -0.78, -1.3),
			c(255, 190, 40),
			{ parent = swing, material = Enum.Material.Neon }
		)
	end
end

-- form 4: the real thing, with wings spread
local function skyDragon(k, p)
	local colors, shade = PartKit.colors, PartKit.shade
	local neon = Enum.Material.Neon
	local fire = c(255, 200, 40)
	k:egg(v(2.5, 2.7, 2.6), v(0, 1.9, 0.5), p.primary)
	k:egg(v(1.6, 2.1, 0.9), v(0, 1.85, -0.55), p.secondary)
	for _, s in { -1, 1 } do
		k:egg(v(1.1, 1.6, 1.6), v(1.15 * s, 1.05, 0.8), p.primary)
		k:egg(v(0.95, 0.55, 1.25), v(1.2 * s, 0.28, 0.1), p.secondary)
		k:rod(v(0.75 * s, 2.2, -0.35), v(0.95 * s, 0.35, -0.9), 0.62, p.primary)
		-- wing: bone plus two membranes
		local root, elbow, tip = v(0.8 * s, 2.9, 1), v(2.3 * s, 5, 1.2), v(3.8 * s, 4.3, 1.4)
		k:rod(root, elbow, 0.38, p.primary)
		k:rod(elbow, tip, 0.28, p.primary)
		k:box(v(2, 1.9, 0.14), v(2 * s, 3.55, 1.2), p.accent, { rot = v(0, 0, 45 * s) })
		k:box(v(1.5, 1.4, 0.16), v(2.95 * s, 3.85, 1.3), shade(p.accent, 0.3), { rot = v(0, 0, 18 * s) })
	end
	k:rod(v(0, 0.9, 1.5), v(1.6, 0.6, 2.7), 0.8, p.primary)
	k:diamond(0.95, 0.35, v(1.95, 0.75, 2.95), fire, { rot = v(0, 40, 0), material = neon })

	local swing = k:swing(v(0, 2.7, -0.1))
	local inSwing = { parent = swing }
	local head = v(0, 4.55, -0.7)
	k:rod(v(0, 2.6, 0.1), head + v(0, -0.3, 0.3), 1.15, p.primary, inSwing)
	k:ball(2.1, head, p.primary, inSwing)
	k:egg(v(1.35, 0.8, 1.45), head + v(0, -0.3, -1.05), shade(p.primary, 0.2), inSwing)
	k:egg(v(1.05, 0.4, 1.05), head + v(0, -0.86, -0.9), p.secondary, inSwing)
	k:egg(v(0.8, 0.4, 0.9), head + v(0, -0.62, -1.1), fire, { parent = swing, material = neon })
	face(k, head, 0.92, colors.eye, c(70, 25, 20), swing)
	for _, s in { -1, 1 } do
		k:rod(head + v(0.55 * s, 0.7, 0.2), head + v(1.25 * s, 1.9, 0.9), 0.38, colors.gold, inSwing)
	end
	k:diamond(0.75, 0.3, v(0, 3.35, 0.95), fire, { rot = v(0, 90, 0), material = neon })
	k:muzzle(head + v(0, -0.6, -1.85))
	k:aura(c(255, 130, 30), 4)
end

function hero.build(k, form, p)
	if form == 4 then
		skyDragon(k, p)
	else
		pup(k, form, p)
	end
end

return hero
