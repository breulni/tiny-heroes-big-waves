-- Dark basalt map: hot orange, magenta, bone and crimson with glowing accents.
local Kit = require(script.Parent.Parent.MonsterKit)
local V3, C = Vector3.new, Color3.fromRGB
local Neon, Slate = Enum.Material.Neon, Enum.Material.Slate

local monsters = {}

function monsters.CinderBug(k)
	local size, pos = V3(2.9, 2.3, 3.0), V3(0, 1.45, 0)
	k:blob(size, pos, C(255, 120, 25))
	k:eyes({ dx = 0.55, y = 1.75, z = Kit.front(size, pos, 0.55, 1.75), r = 0.48, white = C(255, 240, 140) })
	for _, s in { -1, 1 } do
		k:blob(V3(0.45, 0.45, 0.45), V3(s * 0.8, 3.0, -0.6), C(255, 225, 60), nil, Neon)
	end
	k:blob(V3(3.2, 0.7, 2.2), V3(0, 0.35, 0.1), C(140, 35, 30))
	k:feet(C(90, 20, 20), 1.15, -1.0, 0.7)
end

function monsters.MagmaShell(k)
	local bone, skin = C(214, 200, 180), C(235, 80, 40)
	k:blob(V3(3.3, 2.7, 2.8), V3(0, 1.55, 0.35), bone, nil, Slate)
	k:blob(V3(2.1, 1.7, 1.4), V3(0, 1.15, -0.95), skin)
	k:eyes({ dx = 0.45, y = 1.45, z = -1.6, r = 0.36 })
	k:feet(skin, 1.15, -0.55, 0.95)
	-- armor rim over the face and glowing cracks
	k:block(V3(2.4, 0.45, 0.9), V3(0, 2.15, -1.05), bone, V3(12, 0, 0), Slate)
	k:block(V3(0.5, 0.35, 2.0), V3(0, 2.9, 0.4), C(255, 100, 0), nil, Neon)
end

function monsters.AshBat(k)
	local pink, wing = C(235, 70, 185), C(150, 55, 190)
	local size, pos = V3(2.0, 1.9, 1.8), V3(0, 1.8, 0)
	k:blob(size, pos, pink)
	k:eyes({ dx = 0.4, y = 2.0, z = Kit.front(size, pos, 0.4, 2.0), r = 0.4, white = C(255, 240, 140) })
	k:wedge(V3(0.14, 0.35, 0.22), V3(0.22, 1.45, -0.9), Kit.WHITE, V3(0, 0, 180))
	for _, s in { -1, 1 } do
		k:wedge(V3(0.2, 0.8, 0.45), V3(s * 0.6, 2.95, 0), pink, V3(0, 0, -s * 18))
	end
	for _, s in { -1, 1 } do
		k:wing(s < 0 and "WingL" or "WingR", V3(s * 0.85, 2.0, 0.1), function()
			k:wedge(
				V3(0.16, 1.4, 1.9),
				V3(s * 1.75, 2.35, 0.1),
				wing,
				CFrame.Angles(0, 0, s * 0.3) * CFrame.Angles(0, s * math.pi / 2, 0)
			)
		end)
	end
end

function monsters.LavaGolem(k)
	k.k *= 0.9
	local rock, dark, glow = C(168, 132, 118), C(120, 90, 88), C(255, 95, 0)
	for _, s in { -1, 1 } do
		k:block(V3(0.9, 0.9, 1.1), V3(s * 0.65, 0.45, 0), dark, nil, Slate)
		k:block(V3(1.0, 0.9, 1.2), V3(s * 1.55, 2.6, 0), rock, V3(0, 0, -s * 20), Slate)
		k:block(V3(0.8, 1.5, 0.9), V3(s * 1.8, 1.45, -0.2), dark, V3(-10, 0, s * 8), Slate)
		k:block(V3(0.55, 0.3, 0.14), V3(s * 0.38, 2.9, -0.96), C(255, 245, 120), V3(0, 0, s * 18), Neon)
	end
	k:block(V3(2.3, 1.7, 1.5), V3(0, 1.7, 0), rock, nil, Slate)
	k:block(V3(1.6, 1.1, 1.2), V3(0, 2.95, -0.3), rock, nil, Slate)
	k:block(V3(0.7, 0.7, 0.2), V3(0, 1.75, -0.74), glow, V3(0, 0, 45), Neon)
	k:block(V3(1.9, 0.16, 0.14), V3(0, 1.2, -0.74), glow, V3(0, 0, 8), Neon)
	k:block(V3(0.9, 0.18, 0.12), V3(0, 2.6, -0.92), C(70, 30, 25))
	k:blob(V3(0.8, 1.0, 0.8), V3(0.25, 3.65, -0.2), glow, V3(0, 0, -18), Neon)
	for _, s in { -1, 1 } do
		k:wedge(V3(0.5, 1.5, 0.8), V3(s * 1.75, 3.6, 0.1), dark, V3(0, 0, -s * 18), Slate)
		k:block(V3(0.3, 1.0, 0.3), V3(s * 1.2, 3.55, 0.45), glow, V3(0, 0, -s * 30), Neon)
	end
	k:aura(glow, 4.6)
end

function monsters.QueenIgnara(k)
	k.k *= 0.82 -- keeps the boss near 13 studs
	local dress, gold = C(215, 35, 65), C(255, 198, 45)
	local skin, flame, ember = C(255, 165, 110), C(255, 85, 0), C(255, 165, 20)
	-- tiered gown
	k:cylinder(0.65, 2.7, V3(0, 0.33, 0), C(140, 20, 60))
	k:cylinder(0.65, 2.15, V3(0, 0.95, 0), dress)
	k:cylinder(0.65, 1.6, V3(0, 1.55, 0), dress)
	k:cylinder(0.12, 2.75, V3(0, 0.66, 0), gold)
	-- golden breastplate
	k:blob(V3(1.45, 1.0, 1.15), V3(0, 2.05, 0), gold)
	k:blob(V3(0.35, 0.4, 0.2), V3(0, 2.05, -0.58), C(255, 60, 40), nil, Neon)
	for _, s in { -1, 1 } do
		k:blob(V3(0.75, 0.5, 0.75), V3(s * 0.85, 2.35, 0), gold, V3(0, 0, -s * 25))
		k:blob(V3(0.35, 1.2, 0.35), V3(s * 1.15, 1.8, -0.15), skin, V3(-20, 0, s * 35))
		k:blob(V3(0.45, 0.45, 0.45), V3(s * 1.5, 1.35, -0.4), ember, nil, Neon)
		-- flame hair
		k:blob(V3(0.75, 1.7, 0.8), V3(s * 0.8, 2.8, 0.25), flame, V3(0, 0, -s * 22), Neon)
	end
	k:blob(V3(1.7, 1.7, 0.9), V3(0, 2.95, 0.4), flame, nil, Neon)
	local size, pos = V3(1.45, 1.3, 1.3), V3(0, 2.9, -0.1)
	k:blob(size, pos, skin)
	k:eyes({ dx = 0.3, y = 2.97, z = Kit.front(size, pos, 0.3, 2.97) + 0.02, r = 0.22 })
	k:brows({ dx = 0.32, y = 3.26, z = -0.77, width = 0.5, height = 0.11, color = C(120, 20, 30), tilt = 24 })
	k:blob(V3(0.45, 0.18, 0.14), V3(0, 2.55, -0.67), dress)
	-- crown
	k:cylinder(0.25, 0.95, V3(0, 3.55, -0.1), gold)
	k:wedge(V3(0.18, 0.45, 0.25), V3(0.32, 3.85, -0.2), gold)
	k:wedge(V3(0.18, 0.45, 0.25), V3(-0.32, 3.85, -0.2), gold, V3(0, 180, 0))
	k:block(V3(0.34, 0.34, 0.2), V3(0, 3.82, -0.3), C(255, 60, 40), V3(0, 0, 45), Neon)
	k:blob(V3(0.5, 1.5, 0.5), V3(0, 4.55, 0), ember, nil, Neon)
	k:aura(C(255, 50, 120), 3.9)
end

return monsters
