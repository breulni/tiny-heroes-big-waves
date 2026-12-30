-- Green grass map: violet, orange, brown and gold so nothing sinks into the lawn.
local Kit = require(script.Parent.Parent.MonsterKit)
local V3, C = Vector3.new, Color3.fromRGB
local Wood = Enum.Material.Wood

local monsters = {}

function monsters.Blobbin(k)
	local size, pos = V3(3.5, 2.9, 3.1), V3(0, 1.45, 0)
	k:blob(size, pos, C(150, 90, 230))
	k:eyes({ dx = 0.65, y = 1.95, z = Kit.front(size, pos, 0.65, 1.95), r = 0.5 })
	k:blob(V3(1.2, 0.42, 0.3), V3(0, 1.0, Kit.front(size, pos, 0, 1.0) + 0.04), C(70, 25, 100))
	k:wedge(V3(0.22, 0.36, 0.14), V3(0.3, 0.98, -1.56), Kit.WHITE, V3(0, 0, 180))
	k:feet(C(105, 60, 175), 0.95, -0.7, 0.95)
	k:blob(V3(0.75, 1.0, 0.75), V3(0.1, 3.0, 0.1), C(196, 140, 255), V3(0, 0, -25))
end

function monsters.Scamper(k)
	local orange, cream = C(255, 128, 30), C(255, 232, 190)
	local size, pos = V3(2.3, 2.1, 2.4), V3(0, 1.45, 0)
	k:blob(size, pos, orange)
	k:eyes({ dx = 0.48, y = 1.85, z = Kit.front(size, pos, 0.48, 1.85), r = 0.44 })
	for _, s in { -1, 1 } do
		k:blob(V3(0.55, 1.9, 0.4), V3(s * 0.75, 3.05, 0.25), orange, V3(20, 0, -s * 28))
	end
	k:blob(V3(2.1, 0.7, 1.7), V3(0, 0.33, -0.3), cream)
	k:blob(V3(1.1, 1.1, 1.1), V3(0, 1.5, 1.4), cream)
	k:feet(orange, 0.85, -0.75, 0.7)
end

function monsters.Stumpling(k)
	local bark = C(150, 88, 45)
	k:cylinder(2.65, 2.8, V3(0, 1.33, 0), bark, nil, Wood)
	k:cylinder(0.3, 2.45, V3(0, 2.75, 0), C(235, 190, 120))
	k:eyes({ dx = 0.55, y = 2.0, z = -1.36, r = 0.42 })
	k:block(V3(1.9, 0.3, 0.3), V3(0, 2.55, -1.35), C(75, 40, 25))
	k:feet(C(95, 55, 30), 0.8, -0.9, 1.0)
	k:blob(V3(1.3, 0.25, 0.65), V3(-0.8, 3.2, 0), C(255, 150, 40), V3(0, 25, 28))
	-- a red mushroom growing out of its head
	k:blob(V3(1.5, 0.95, 1.5), V3(0.55, 3.25, 0.2), C(235, 55, 55), V3(0, 0, -12))
end

function monsters.Grumblestump(k)
	local bark, dark, leaf = C(128, 74, 42), C(82, 45, 28), C(255, 140, 35)
	k:cylinder(2.2, 2.5, V3(0, 1.6, 0), bark, nil, Wood)
	k:cylinder(0.25, 2.2, V3(0, 2.8, 0), C(232, 184, 112))
	k:eyes({ dx = 0.48, y = 2.1, z = -1.2, r = 0.34, white = C(255, 235, 90), material = Enum.Material.Neon })
	k:brows({ dx = 0.52, y = 2.55, z = -1.3, width = 0.95, height = 0.26, color = dark, tilt = 24 })
	k:block(V3(1.2, 0.34, 0.2), V3(0, 1.3, -1.22), C(45, 20, 15))
	for _, s in { -1, 1 } do
		k:block(V3(0.55, 2.0, 0.55), V3(s * 1.6, 1.55, -0.1), bark, V3(-12, 0, s * 32), Wood)
		k:block(V3(1.0, 0.6, 1.5), V3(s * 0.75, 0.3, -0.35), dark, V3(0, -s * 20, 0), Wood)
		k:blob(V3(1.3, 0.9, 1.3), V3(s * 0.85, 3.05, 0.3), leaf, V3(0, 0, -s * 20))
	end
	for _, s in { -1, 1 } do
		k:block(V3(0.5, 1.6, 0.5), V3(s * 1.2, 3.6, 0.2), dark, V3(0, 0, -s * 42), Wood)
		k:block(V3(0.3, 1.15, 0.3), V3(s * 1.35, 4.3, 0.2), dark, V3(0, 0, s * 12), Wood)
	end
	k:aura(C(255, 120, 30), 4.6)
	k:blob(V3(1.0, 0.65, 1.0), V3(0.05, 3.35, -0.25), C(235, 55, 55))
	k:wedge(V3(0.22, 0.28, 0.14), V3(-0.28, 1.3, -1.34), Kit.WHITE, V3(0, 0, 180))
end

function monsters.KingMossback(k)
	k.k *= 0.9 -- keeps the boss near 13 studs
	local skin, belly = C(186, 96, 150), C(240, 196, 180)
	local shell, gold = C(30, 112, 118), C(255, 200, 40)
	local beard = C(244, 240, 225)
	-- mossy shell behind, a plum coloured old body in front
	k:blob(V3(3.3, 2.6, 2.7), V3(0, 1.75, 0.55), shell, nil, Enum.Material.Grass)
	local size, pos = V3(2.4, 2.3, 2.0), V3(0, 1.65, -0.45)
	k:blob(size, pos, skin)
	k:blob(V3(1.7, 1.1, 0.5), V3(0, 1.0, -1.2), belly)
	k:eyes({ dx = 0.42, y = 2.2, z = Kit.front(size, pos, 0.42, 2.2), r = 0.28 })
	k:brows({ dx = 0.45, y = 2.55, z = -1.38, width = 0.72, height = 0.17, color = beard, tilt = 20 })
	for _, s in { -1, 1 } do
		k:blob(V3(0.95, 0.4, 0.35), V3(s * 0.4, 1.63, -1.5), beard, V3(0, 0, -s * 18))
		k:blob(V3(1.0, 0.7, 1.3), V3(s * 1.15, 0.35, -0.55), skin)
		k:blob(V3(0.65, 1.5, 0.65), V3(s * 1.5, 1.35, -0.55), skin, V3(-15, 0, s * 25))
	end
	k:blob(V3(0.75, 1.0, 0.35), V3(0, 1.15, -1.45), beard)
	-- crown
	k:cylinder(0.38, 1.3, V3(0, 2.92, -0.35), gold, nil, Enum.Material.Metal)
	for _, x in { -0.45, 0, 0.45 } do
		k:block(
			V3(0.3, 0.3, 0.18),
			V3(x, 3.17, -0.75 + math.abs(x) * 0.35),
			gold,
			V3(0, 0, 45),
			Enum.Material.Metal
		)
	end
	k:blob(V3(0.28, 0.28, 0.18), V3(0, 2.92, -1.0), C(240, 40, 70), nil, Enum.Material.Neon)
	k:block(V3(0.45, 1.7, 0.45), V3(0.35, 3.3, 1.35), C(120, 75, 45), V3(18, 0, -8), Wood)
	k:blob(V3(2.3, 1.7, 2.0), V3(0.5, 4.45, 1.75), C(255, 130, 165))
	k:blob(V3(1.4, 1.1, 1.3), V3(-0.55, 4.0, 1.6), C(255, 175, 200))
	k:aura(C(255, 205, 50), 4.2)
	-- growth on the shell
	k:blob(V3(0.85, 0.55, 0.85), V3(1.05, 2.9, 0.75), C(235, 60, 55), V3(0, 0, -30))
	k:blob(V3(0.6, 0.4, 0.6), V3(-1.2, 2.75, 0.9), C(255, 215, 70), V3(0, 0, 30))
	k:blob(V3(0.55, 0.4, 0.55), V3(-0.35, 3.0, 1.2), C(235, 60, 55))
end

return monsters
