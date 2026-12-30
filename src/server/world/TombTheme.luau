-- Tombs of the Sun Kings: long roads through a buried city.
local Theme = {}

local rgb = Color3.fromRGB

Theme.playerSpawn = { 80, 54 }
Theme.style = {
	ground = rgb(178, 142, 98),
	groundMaterial = Enum.Material.Sand,
	shoulder = rgb(150, 116, 78),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(158, 126, 88),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(226, 202, 160),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(206, 176, 128),
	kerbAlt = rgb(168, 138, 98),
	kerbMaterial = Enum.Material.Slate,
	padRim = rgb(150, 124, 92),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(214, 190, 150),
	stone = rgb(176, 146, 104),
	gateStone = rgb(96, 74, 54),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(255, 180, 60),
	overgrowth = rgb(150, 118, 74),
}

function Theme.decorate(_ctx) end

return Theme
