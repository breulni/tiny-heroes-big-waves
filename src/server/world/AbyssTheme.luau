-- The Abyss Gate: the last ground before the end of the world.
local Theme = {}

local rgb = Color3.fromRGB

Theme.playerSpawn = { 14, 40 }
Theme.style = {
	ground = rgb(62, 66, 84),
	groundMaterial = Enum.Material.Basalt,
	shoulder = rgb(54, 54, 70),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(84, 88, 110),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(170, 178, 204),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(126, 132, 160),
	kerbAlt = rgb(88, 94, 120),
	kerbMaterial = Enum.Material.Slate,
	padRim = rgb(104, 110, 138),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(154, 162, 192),
	stone = rgb(100, 106, 132),
	gateStone = rgb(40, 42, 58),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(70, 225, 255),
	overgrowth = rgb(50, 54, 76),
}

function Theme.decorate(_ctx) end

return Theme
