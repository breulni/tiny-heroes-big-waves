-- Low poly monster models built from parts. The client only draws these.
local Monsters = require(script.Parent.Parent.config.Monsters)
local MonsterKit = require(script.Parent.MonsterKit)

local builders = {}
for _, theme in { "SunnyVillage", "FrozenHarbor", "VolcanoPath", "ShatteredCrown" } do
	for id, builder in require(script.Parent.monsters[theme]) do
		builders[id] = builder
	end
end

local MonsterModels = {}

function MonsterModels.build(monsterId)
	local def = Monsters[monsterId]
	local builder = builders[monsterId]
	assert(def and builder, "unknown monster " .. tostring(monsterId))
	local kit = MonsterKit.new(monsterId, def)
	builder(kit)
	return kit:finish()
end

return MonsterModels
