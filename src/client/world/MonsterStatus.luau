-- What a monster carries with it: its shield, fire, rage, and the marks the fight leaves on it. Made when first
-- needed, removed with the model.
local Bonds = require(script.Parent.Bonds)
local BossWarnings = require(script.Parent.BossWarnings)
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local Signs = require(script.Parent.Signs)

local MonsterStatus = {}

local V3 = Vector3.new
local RAGE = Color3.fromRGB(255, 40, 40)
local SHIELD = Color3.fromRGB(90, 205, 255)
local BURNING, SHIELDED, ENRAGED, BRACED = 4, 8, 16, 128

local function carrier(monster, height)
	local at = Instance.new("Attachment")
	at.Position = V3(0, monster.height * height, 0)
	at.Parent = monster.model.PrimaryPart
	return at
end

-- A thin ring round the feet and a small shield over the head: ten of them in a row stay readable.
local function raiseShield(monster)
	local color = SHIELD:Lerp(monster.color, 0.25)
	local size = math.sqrt(monster.def.size)
	monster.shield = {
		color = color,
		radius = 1.5 * size,
		ring = Signs.ring(color, 12),
		badge = Signs.badge("shield", color, monster.model.PrimaryPart, monster.height + 2, 1.1 * size),
	}
end

local function dropShield(monster)
	local shield = monster.shield
	if shield then
		monster.shield = nil
		Signs.drop(shield.ring)
		Signs.drop(shield.badge)
	end
end

-- Called when the flags of a monster change.
function MonsterStatus.apply(monster)
	local flags = monster.flags
	Bonds.apply(monster)
	-- only when the bit itself changes: events raise and break these too
	local braced = bit32.band(flags, BRACED) ~= 0
	if braced ~= (monster.bracedBit == true) then
		monster.bracedBit = braced
		if monster.def.boss then
			BossWarnings.ward(monster, braced)
		elseif braced then
			BossWarnings.raiseWall(monster)
		else
			BossWarnings.breakWall(monster)
		end
	end
	local size = math.sqrt(monster.def.size)
	local shielded = bit32.band(flags, SHIELDED) ~= 0
	if shielded and not monster.shield then
		raiseShield(monster)
	elseif not shielded and monster.shield then
		MonsterStatus.breakShield(monster)
	end
	local burning = bit32.band(flags, BURNING) ~= 0
	if burning and not monster.flames and not Effects.isSlow() then
		monster.flames = Bursts.loop("fire", carrier(monster, 0.35), nil, 1.5 * size)
	end
	if monster.flames then
		monster.flames.Enabled = burning
	end
	local raging = bit32.band(flags, ENRAGED) ~= 0
	if raging and not monster.rage then
		monster.rage = Bursts.loop("haze", carrier(monster, 0.3), RAGE, 2.2 * size, 1.4)
	end
end

function MonsterStatus.follow(monster, position: Vector3, clock: number)
	Bonds.follow(monster, position)
	BossWarnings.follow(monster, position, clock)
	BossWarnings.followWall(monster, position)
	local shield = monster.shield
	if shield then
		Signs.lay(shield.ring, V3(position.X, 0.45, position.Z), shield.radius)
	end
end

function MonsterStatus.breakShield(monster)
	local shield = monster.shield
	if not shield then
		return
	end
	dropShield(monster)
	local at = monster.model:GetPivot().Position + V3(0, monster.height * 0.5, 0)
	local size = math.sqrt(monster.def.size)
	Bursts.at("shards", at, shield.color, 0.9 * size, 10)
	Bursts.at("ring", V3(at.X, 0.5, at.Z), shield.color, 2.4 * size)
end

-- The monster is gone, without any show.
function MonsterStatus.clear(monster)
	Bonds.clear(monster)
	BossWarnings.clear(monster)
	dropShield(monster)
end

return MonsterStatus
