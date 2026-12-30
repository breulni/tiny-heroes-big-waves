-- Blackwater Mire: a drowned temple in a wide swamp.
local Theme = {}

local rgb = Color3.fromRGB

Theme.playerSpawn = { 70, 24 }
Theme.style = {
	ground = rgb(66, 78, 62),
	groundMaterial = Enum.Material.Mud,
	shoulder = rgb(62, 58, 48),
	shoulderMaterial = Enum.Material.Ground,
	pathEdge = rgb(86, 94, 80),
	pathEdgeMaterial = Enum.Material.Slate,
	path = rgb(168, 172, 148),
	pathMaterial = Enum.Material.Cobblestone,
	kerb = rgb(128, 136, 116),
	kerbAlt = rgb(96, 104, 88),
	kerbMaterial = Enum.Material.Slate,
	padRim = rgb(112, 122, 104),
	padRimMaterial = Enum.Material.Slate,
	padTop = rgb(158, 168, 146),
	stone = rgb(108, 118, 104),
	gateStone = rgb(52, 60, 52),
	gateMaterial = Enum.Material.Slate,
	gateGlow = rgb(110, 255, 120),
	overgrowth = rgb(58, 74, 44),
}

function Theme.decorate(_ctx) end

return Theme
