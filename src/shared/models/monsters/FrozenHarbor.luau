-- White ice map: deep blues, coral and navy with gold so every monster stays readable on snow.
local Kit = require(script.Parent.Parent.MonsterKit)
local V3, C = Vector3.new, Color3.fromRGB
local Ice, Metal = Enum.Material.Ice, Enum.Material.Metal

local monsters = {}

function monsters.SnowLump(k)
	local blue = C(70, 160, 245)
	local size, pos = V3(3.4, 2.5, 3.0), V3(0, 1.25, 0)
	k:blob(size, pos, blue)
	k:eyes({ dx = 0.6, y = 1.7, z = Kit.front(size, pos, 0.6, 1.7), r = 0.48 })
	k:blob(V3(0.5, 0.45, 0.6), V3(0, 1.15, -1.55), C(255, 130, 30))
	k:feet(C(35, 90, 190), 0.95, -0.65, 0.95)
	k:blob(V3(1.8, 0.8, 1.8), V3(0, 2.55, 0.1), C(35, 70, 170))
	k:blob(V3(0.75, 0.75, 0.75), V3(0, 3.1, 0.2), C(255, 80, 100))
end

function monsters.SkaterCrab(k)
	local red = C(240, 66, 60)
	local size, pos = V3(2.8, 1.6, 2.1), V3(0, 1.3, 0)
	k:blob(size, pos, red)
	k:eyes({ dx = 0.45, y = 2.3, z = -0.55, r = 0.45 })
	for _, s in { -1, 1 } do
		k:blob(V3(1.15, 1.35, 0.8), V3(s * 1.7, 1.75, -0.65), C(255, 112, 80), V3(0, 0, -s * 30))
	end
	-- one broad skate blade
	k:block(V3(1.9, 0.3, 2.5), V3(0, 0.35, 0), C(70, 90, 130), nil, Metal)
	for _, s in { -1, 1 } do
		k:block(V3(0.18, 0.8, 0.18), V3(s * 0.45, 1.9, -0.5), red)
	end
end

function monsters.IceBrute(k)
	local body, plate = C(48, 86, 190), C(150, 225, 255)
	local size, pos = V3(2.8, 2.7, 2.2), V3(0, 1.65, 0)
	k:blob(size, pos, body)
	k:eyes({ dx = 0.48, y = 2.25, z = Kit.front(size, pos, 0.48, 2.25), r = 0.36 })
	k:blob(V3(2.3, 1.15, 2.1), V3(0, 2.8, 0), plate, nil, Ice)
	for _, s in { -1, 1 } do
		-- ice pauldrons are the armor
		k:block(V3(1.1, 0.9, 1.4), V3(s * 1.2, 1.55, -0.1), plate, V3(0, 0, -s * 14), Ice)
		k:blob(V3(0.9, 0.9, 0.9), V3(s * 1.6, 0.7, -0.45), C(150, 225, 255), nil, Ice)
	end
	k:feet(C(30, 55, 130), 0.75, -0.5, 1.0)
end

function monsters.WalrusWarden(k)
	local fur, snout = C(150, 92, 70), C(226, 170, 140)
	local navy, gold = C(30, 52, 120), C(255, 196, 45)
	local size, pos = V3(3.1, 2.8, 2.6), V3(0, 1.4, 0)
	k:blob(size, pos, fur)
	k:eyes({ dx = 0.5, y = 2.2, z = Kit.front(size, pos, 0.5, 2.2), r = 0.3 })
	for _, s in { -1, 1 } do
		k:blob(V3(1.0, 0.7, 0.7), V3(s * 0.42, 1.6, -1.3), snout)
		k:block(V3(0.24, 1.05, 0.24), V3(s * 0.45, 0.95, -1.55), Kit.WHITE, V3(10, 0, s * 6))
		k:blob(V3(1.3, 0.55, 1.2), V3(s * 1.5, 0.3, -0.45), C(115, 68, 55), V3(0, -s * 25, 0))
	end
	k:blob(V3(0.45, 0.3, 0.3), V3(0, 1.9, -1.55), C(60, 30, 40))
	-- warden helmet and belt
	k:blob(V3(2.25, 1.35, 2.1), V3(0, 2.85, 0.15), navy, nil, Metal)
	k:cylinder(0.22, 2.4, V3(0, 2.62, 0.15), gold, V3(-8, 0, 0))
	k:blob(V3(0.4, 0.75, 0.4), V3(0, 3.55, 0.15), gold)
	k:cylinder(0.5, 3.12, V3(0, 0.95, 0), navy, nil, Metal)
	k:block(V3(0.65, 0.55, 0.2), V3(0, 0.82, -1.55), gold)
	k:block(V3(0.24, 3.6, 0.24), V3(2.15, 2.0, -0.5), gold, nil, Metal)
	k:block(V3(1.3, 0.22, 0.22), V3(2.15, 3.35, -0.5), gold, nil, Metal)
	for _, s in { -1, 1 } do
		k:block(V3(1.0, 0.32, 0.32), V3(2.15 + s * 0.42, 0.55, -0.5), gold, V3(0, 0, s * 35), Metal)
	end
	k:aura(C(255, 140, 40), 4.4)
end

function monsters.FrozenAdmiral(k)
	k.k *= 0.86 -- keeps the boss near 13 studs
	local coat, gold = C(28, 40, 98), C(255, 196, 45)
	local skin, frost = C(95, 200, 215), C(212, 244, 255)
	-- coat and legs
	for _, s in { -1, 1 } do
		k:block(V3(0.7, 0.55, 1.1), V3(s * 0.55, 0.27, -0.1), C(20, 18, 35))
	end
	k:blob(V3(2.3, 2.2, 1.8), V3(0, 1.3, 0), coat)
	k:block(V3(0.5, 1.25, 0.2), V3(0, 1.35, -0.88), C(200, 40, 60))
	for _, s in { -1, 1 } do
		k:blob(V3(0.22, 0.22, 0.15), V3(s * 0.45, 1.5, -0.9), gold)
		k:blob(V3(0.22, 0.22, 0.15), V3(s * 0.45, 1.05, -0.9), gold)
		k:blob(V3(0.95, 0.45, 0.95), V3(s * 1.15, 2.05, 0), gold, V3(0, 0, -s * 18))
		k:blob(V3(0.55, 1.35, 0.6), V3(s * 1.35, 1.35, -0.1), coat, V3(0, 0, s * 20))
	end
	-- head with icy beard
	local size, pos = V3(1.6, 1.4, 1.4), V3(0, 2.55, -0.15)
	k:blob(size, pos, skin)
	k:eyes({ dx = 0.32, y = 2.72, z = Kit.front(size, pos, 0.32, 2.72) + 0.02, r = 0.23 })
	k:brows({ dx = 0.34, y = 3.0, z = -0.88, width = 0.55, height = 0.13, color = frost, tilt = 22 })
	k:blob(V3(1.25, 0.7, 0.5), V3(0, 2.15, -0.8), frost, nil, Ice)
	k:wedge(V3(0.35, 0.65, 0.3), V3(0, 1.72, -0.95), frost, V3(0, 0, 180), Ice)
	-- admiral hat
	k:blob(V3(2.55, 0.95, 0.85), V3(0, 3.28, -0.15), coat)
	k:blob(V3(1.2, 0.85, 1.05), V3(0, 3.42, -0.05), coat)
	k:block(V3(0.34, 0.34, 0.12), V3(0, 3.35, -0.66), gold, V3(0, 0, 45))
	-- icicle sabre
	k:block(V3(0.55, 0.16, 0.16), V3(1.6, 0.95, -0.4), gold)
	k:block(V3(0.2, 1.7, 0.12), V3(1.6, 1.85, -0.4), C(170, 235, 255), V3(0, 0, -8), Ice)
	k:block(V3(0.14, 3.9, 0.14), V3(-0.9, 3.0, 0.85), gold)
	k:block(V3(1.9, 1.15, 0.1), V3(-1.9, 4.3, 0.85), C(205, 40, 65))
	k:aura(C(90, 200, 255), 4.2)
end

return monsters
