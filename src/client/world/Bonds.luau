-- What the heroes of the players and the defenders do for each other, made visible:
--   SUNDERED  a broken shield and glowing cracks; defenders that hit it strike heavier and in orange
--   IGNITE    the poison bursts open, from the monster to everyone it reaches
--   MARKED    a hunter's ring with an arrow above it; every defender that shoots at it leaves a line of light
-- Nothing here looks monsters up: RunView, CombatEvents and MonsterStatus hand them in.
local Bursts = require(script.Parent.Bursts)
local Effects = require(script.Parent.Effects)
local Fx = require(script.Parent.Fx)
local Numbers = require(script.Parent.Numbers)
local Signs = require(script.Parent.Signs)
local Sound = require(script.Parent.Sound)

local Bonds = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local SUNDERED, MARKED = 32, 64 -- snapshot flags
local ORANGE, POISON, HUNT = C(255, 130, 30), C(140, 225, 60), C(90, 230, 90)
local WORD_GAP = 1.5
local HIT_GAP, LINE_GAP = 0.3, 0.3

local shown = {} -- [monster] = true while it carries a sign of ours
local saidAt = {} -- [word] = when
local hitAt = setmetatable({}, { __mode = "k" }) -- [monster] = last orange impact
local lineAt = {} -- [towerId] = last line of light

local function say(word: string, position: Vector3, color: Color3)
	local now = os.clock()
	if now - (saidAt[word] or -10) < WORD_GAP then
		return
	end
	saidAt[word] = now
	Numbers.word(position, word, color)
end

local function above(target): Vector3
	return target.centre + V3(0, target.height * 0.7, 0)
end

local function dropSunder(monster)
	local sunder = monster.sunder
	if not sunder then
		return
	end
	monster.sunder = nil
	Signs.drop(sunder.badge)
	for _, crack in sunder.cracks do
		Signs.drop(crack)
	end
end

local function raiseSunder(monster)
	local size = math.sqrt(monster.def.size)
	local cracks = {}
	for i = 1, 2 do
		cracks[i] = Signs.part("Block", ORANGE, Enum.Material.Neon, 0.1)
		cracks[i].Size = V3(0.22, 0.05, (3.6 - i * 0.6) * size)
	end
	monster.sunder = {
		badge = Signs.badge("broken", ORANGE, monster.model.PrimaryPart, monster.height + 2.4, 1.3 * size),
		cracks = cracks,
		turn = (monster.id % 6) * 0.5,
	}
end

local function dropMark(monster)
	local mark = monster.mark
	if not mark then
		return
	end
	monster.mark = nil
	Signs.drop(mark.ring)
	Signs.drop(mark.badge)
end

local function raiseMark(monster)
	local size = math.sqrt(monster.def.size)
	monster.mark = {
		ring = Signs.ring(HUNT, 18),
		badge = Signs.badge("arrow", HUNT, monster.model.PrimaryPart, monster.height + 4.2, 1.7 * size),
		radius = 2.3 * size,
	}
end

-- The flags of a monster changed.
function Bonds.apply(monster)
	local sundered = bit32.band(monster.flags, SUNDERED) ~= 0
	if sundered and not monster.sunder then
		raiseSunder(monster)
	elseif not sundered then
		dropSunder(monster)
	end
	local marked = bit32.band(monster.flags, MARKED) ~= 0
	if marked and not monster.mark then
		raiseMark(monster)
	elseif not marked then
		dropMark(monster)
	end
	shown[monster] = if monster.sunder or monster.mark then true else nil
end

function Bonds.follow(monster, position: Vector3)
	local sunder, mark = monster.sunder, monster.mark
	if sunder then
		local at = V3(position.X, 0.46, position.Z)
		for i, crack in sunder.cracks do
			crack.CFrame = CFrame.new(at) * CFrame.Angles(0, sunder.turn + i * 1.9, 0)
		end
	end
	if mark then
		Signs.lay(mark.ring, V3(position.X, 0.5, position.Z), mark.radius)
	end
end

function Bonds.clear(monster)
	dropSunder(monster)
	dropMark(monster)
	shown[monster] = nil
end

-- targets = what MonsterView.target gives. mine = the own hero did it.
function Bonds.sunder(targets, mine: boolean)
	for i, target in targets do
		if i > 5 then
			break
		end
		Bursts.at("shards", target.centre, ORANGE, target.size, 7)
		Bursts.at("ring", V3(target.foot.X, 0.5, target.foot.Z), ORANGE, 3 * target.size)
	end
	if targets[1] then
		Sound.play("bond_sunder")
		if mine then
			say("SUNDERED", above(targets[1]), ORANGE)
		end
	end
end

-- The poison goes off at `centre` and reaches `targets`.
function Bonds.ignite(centre: Vector3, radius: number, targets, damage: number?, mine: boolean)
	local ground = V3(centre.X, 0.5, centre.Z)
	Bursts.at("blast", centre, POISON, radius * 0.4, 6)
	Bursts.at("blast", centre + V3(0, 1, 0), ORANGE, radius * 0.25, 3)
	Bursts.at("ring", ground, POISON, radius)
	Bursts.at("ring", ground, ORANGE, radius * 0.65)
	Bursts.at("embers", centre, POISON, 1.2, 12)
	local lines = 0
	for _, target in targets do
		if lines >= 8 then
			break
		end
		if (target.centre - centre).Magnitude > 0.5 then
			lines += 1
			Fx.beam(centre, target.centre, 0.35, if lines % 2 == 0 then ORANGE else POISON, 0.25)
			Bursts.at("sparks", target.centre, ORANGE, 0.8, 5)
		end
	end
	if mine then
		say("IGNITE!", centre + V3(0, 5, 0), POISON)
		if damage then
			for i = 1, math.min(#targets, 3) do
				Numbers.damage(targets[i].centre + V3(0, 2, 0), damage, ORANGE, true)
			end
		end
	end
	Sound.play("bond_ignite")
end

function Bonds.mark(target, mine: boolean)
	Bursts.at("ring", V3(target.foot.X, 0.5, target.foot.Z), HUNT, 5 * target.size)
	Bursts.at("stars", above(target), HUNT, 1.2, 5)
	Sound.play("bond_mark")
	if mine then
		say("MARKED", above(target) + V3(0, 2, 0), HUNT)
	end
end

-- A defender shoots at this monster: the shot leaves `wind` seconds from now and lands after `wait`.
function Bonds.towerHit(monster, towerId: number, from: Vector3, wind: number, wait: number)
	local flags = monster.flags
	local now = os.clock()
	local foot = monster.model:GetPivot().Position
	local centre = foot + V3(0, monster.height * 0.5, 0)
	if bit32.band(flags, MARKED) ~= 0 and now - (lineAt[towerId] or 0) > LINE_GAP then
		lineAt[towerId] = now
		Fx.beam(from, centre, 0.16, HUNT, 0.18, wind)
	end
	if bit32.band(flags, SUNDERED) ~= 0 and now - (hitAt[monster] or 0) > HIT_GAP then
		hitAt[monster] = now
		Effects.after(wait, function()
			Bursts.at("sparks", centre, ORANGE, 1.6, 12)
			Bursts.at("blast", centre, ORANGE, 1.8 * math.sqrt(monster.def.size), 3)
		end)
	end
end

function Bonds.reset()
	for monster in shown do
		Bonds.clear(monster)
	end
	table.clear(saidAt)
	table.clear(lineAt)
end

return Bonds
