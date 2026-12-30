-- What a monster carries with it: shield bubble, fire, rage. Made when first needed, removed with the model.
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local Fx = require(script.Parent.Fx)

local MonsterStatus = {}

local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local RAGE = Color3.fromRGB(255, 40, 40)
local BURNING, SHIELDED, ENRAGED = 4, 8, 16

local function bubble(monster)
	local size = monster.height * 1.25
	local ball = Instance.new("Part")
	ball.Name = "Shield"
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.ForceField
	ball.Color = monster.color
	ball.Transparency = -0.5 -- a forcefield is faint; below zero makes it glow stronger
	ball.Size = V3(size, size, size)
	ball.Anchored = true
	ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = false, false, false, false
	ball.CFrame = monster.model:GetPivot()
	-- outside the model, so its pose is left alone
	ball.Parent = Effects.folder()
	return ball
end

local function carrier(monster, height)
	local at = Instance.new("Attachment")
	at.Position = V3(0, monster.height * height, 0)
	at.Parent = monster.model.PrimaryPart
	return at
end

-- Called when the flags of a monster change.
function MonsterStatus.apply(monster)
	local flags = monster.flags
	local size = math.sqrt(monster.def.size)
	local shielded = bit32.band(flags, SHIELDED) ~= 0
	if shielded and not monster.shield then
		monster.shield = bubble(monster)
	elseif not shielded and monster.shield then
		MonsterStatus.breakShield(monster)
	end
	local burning = bit32.band(flags, BURNING) ~= 0
	if burning and not monster.flames and not Effects.isSlow() then
		monster.flames = Bursts.loop("fire", carrier(monster, 0.35), nil, 1.7 * size)
	end
	if monster.flames then
		monster.flames.Enabled = burning
	end
	local raging = bit32.band(flags, ENRAGED) ~= 0
	if raging and not monster.rage then
		monster.rage = Bursts.loop("haze", carrier(monster, 0.3), RAGE, 2.6 * size, 2)
	end
end

function MonsterStatus.follow(monster, position: Vector3, clock: number)
	local shield = monster.shield
	if shield then
		shield.CFrame = CFrame.new(position + V3(0, monster.height * 0.5, 0))
			* CFrame.Angles(0, clock * 0.7, 0)
	end
end

function MonsterStatus.breakShield(monster)
	if not monster.shield then
		return
	end
	monster.shield:Destroy()
	monster.shield = nil
	local at = monster.model:GetPivot().Position + V3(0, monster.height * 0.5, 0)
	local size = math.sqrt(monster.def.size)
	Bursts.at("shards", at, monster.color, 1.3 * size, 16)
	Bursts.at("ring", at, monster.color, monster.height)
	Bursts.at("glow", at, WHITE, monster.height * 1.8)
	Fx.debris(at, monster.color:Lerp(WHITE, 0.3), 5, 0.8 * size, 15, 0.5, 0, Enum.Material.Glass)
end

-- The monster is gone, without any show.
function MonsterStatus.clear(monster)
	if monster.shield then
		monster.shield:Destroy()
		monster.shield = nil
	end
end

return MonsterStatus
