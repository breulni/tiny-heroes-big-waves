-- The avatars of players while they fight: swings, and what every blow and skill looks like when the server says so.
-- Your own swing starts at the press of the button; what it hits follows a moment later.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Finishes = require(Shared.config.Finishes)
local Looks = require(Shared.config.Looks)
local AvatarPose = require(script.Parent.AvatarPose)
local CombatEvents = require(script.Parent.CombatEvents)
local Effects = require(script.Parent.Effects)
local FighterFx = require(script.Parent.FighterFx)
local HeroMoments = require(script.Parent.HeroMoments)
local MonsterView = require(script.Parent.MonsterView)
local Sound = require(script.Parent.Sound)

local FighterView = {}

-- Fight fills this in: your own hero attacked by itself.
FighterView.onAuto = nil :: ((any) -> ())?

-- Every kind of weapon has its own combo of three moves (see AvatarPose), with the light behind the weapon.
-- Looks only: the moments of the blows and what they do are the same for all of them.
local LEFT = { roll = 0.5, from = 1.9, to = -1.5, time = 0.12, size = 1.25 }
local RIGHT = { roll = -0.35, from = -1.9, to = 1.6, time = 0.12, size = 1.25 }
local DOWN = { front = true, roll = 0, from = -1.4, to = 1.5, time = 0.14, size = 1.45 }
local UP = { front = true, roll = 0, from = 1.3, to = -1.5, time = 0.12, size = 1.3 }
local ROUND = { roll = 0.12, from = 3, to = -2.6, time = 0.18, size = 1.5 }
local STAB = { roll = 1.2, from = 0.5, to = -0.5, time = 0.08, size = 1.6 }
local STYLES = {
	sword = {
		{ pose = "slashLeft", arc = LEFT },
		{ pose = "slashRight", arc = RIGHT },
		{ pose = "chop", arc = DOWN },
	},
	blade = {
		{ pose = "slashRight", arc = RIGHT },
		{ pose = "uppercut", arc = UP },
		{ pose = "sweep", arc = ROUND },
	},
	rapier = {
		{ pose = "thrust", arc = STAB },
		{ pose = "slashLeft", arc = LEFT },
		{ pose = "chop", arc = DOWN },
	},
	axe = {
		{ pose = "slam", arc = DOWN },
		{ pose = "uppercut", arc = UP },
		{ pose = "sweep", arc = ROUND },
	},
	hammer = {
		{ pose = "sweep", arc = LEFT },
		{ pose = "slam", arc = DOWN },
		{ pose = "chop", arc = DOWN },
	},
	bow = { { pose = "shoot" }, { pose = "shoot" }, { pose = "fullDraw" } },
	quick = { { pose = "snapshot" }, { pose = "snapshot" }, { pose = "shoot" } },
	heavy = { { pose = "fullDraw" }, { pose = "shoot" }, { pose = "fullDraw" } },
}
local STYLE_OF = {
	crescent = "blade",
	flame = "blade",
	crystal = "rapier",
	axe = "axe",
	twinaxe = "axe",
	saw = "axe",
	hammer = "hammer",
	mace = "hammer",
	thorn = "quick",
	recurve = "quick",
	warbow = "heavy",
	winged = "heavy",
	horn = "heavy",
}
local STANDARD = { Warrior = "sword", Ranger = "bow" }
local SKILLS = { Earthbreaker = "quake", ArrowStorm = "volley" }
local HEIGHT = 6.4 -- of an avatar with its helmet, for the arcs
local CHEST = Vector3.new(0, 2.6, 0)
local STAGGER = 1.4

local function rootOf(player: Player?): BasePart?
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The ground under an avatar, looking where it looks.
local function feet(root: BasePart, humanoid: Humanoid?): CFrame
	local drop = root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	local look = root.CFrame.LookVector
	return CFrame.lookAlong(root.Position - Vector3.new(0, drop, 0), Vector3.new(look.X, 0, look.Z))
end

-- The weapon this player carries: how it swings and the colour of its light.
local function weaponOf(player: Player, classId: string): (string, Color3)
	local def = Looks.defs[player:GetAttribute("HeroWeapon") :: any]
	local style = def and STYLE_OF[def.shape] or STANDARD[classId]
	local finish = def and Finishes[def.finish]
	return style, if finish then finish.edge else Classes.defs[classId].color
end

-- The swing itself. at = what the upper body turns to.
function FighterView.swing(player: Player, classId: string, step: number, at: (() -> Vector3?)?)
	local character, root = player.Character, rootOf(player)
	if not Classes.get(classId) then
		return
	end
	local style, color = weaponOf(player, classId)
	local move = STYLES[style][step]
	if not character or not root or not move then
		return
	end
	AvatarPose.play(character, move.pose, at)
	Sound.play(`swing_{classId}`)
	if move.arc then
		-- what HeroMoments.arc wants to know about whoever swings; `shown` follows the avatar
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local view = setmetatable({
			model = character,
			height = HEIGHT,
			side = 1,
			level = if step == Classes.COMBO then 4 else 2,
			root = Vector3.zero,
		}, {
			__index = function(_, key)
				return if key == "shown" then feet(root, humanoid) else nil
			end,
		})
		HeroMoments.arc(view, move.arc, color, 1)
	end
end

local function context(event, run)
	local player = Players:GetPlayerByUserId(event.user)
	local classId = player and player:GetAttribute("Hero")
	local def = classId and Classes.defs[classId]
	if not player or not def then
		return nil
	end
	local root = rootOf(player)
	local spot = run.origin + Vector3.new(event.x, 0, event.z)
	return {
		player = player,
		mine = player == Players.LocalPlayer,
		classId = classId,
		def = def,
		color = select(2, weaponOf(player, classId)),
		from = if root then root.Position else spot + CHEST,
		spot = spot,
	}
end

function FighterView.blow(event, run)
	local ctx = context(event, run)
	if not ctx then
		return
	end
	local heavy = event.step == Classes.COMBO
	if not ctx.mine or event.auto then
		local first = event.targets[1]
		FighterView.swing(ctx.player, ctx.classId, event.step, function()
			return first and MonsterView.position(first)
		end)
	end
	if ctx.mine and event.auto and FighterView.onAuto then
		FighterView.onAuto(event)
	end
	local hits = #event.targets
	if ctx.classId == "Ranger" then
		local last = MonsterView.target(event.targets[hits])
		local to = if last then last.centre else ctx.spot + CHEST
		local from = ctx.from + (to - ctx.from).Unit * 2
		local seconds = FighterFx.flight(from, to)
		FighterFx.arrow(from, to, heavy, ctx.mine, ctx.color)
		local targets = CombatEvents.hero(event, ctx.from, seconds, if heavy then 1.1 else 0.45, ctx.mine)
		Effects.after(seconds, function()
			for _, target in targets do
				FighterFx.arrowHit(target.centre, heavy, ctx.color)
			end
			if hits > 0 then
				Sound.play("impact")
			end
		end)
		return
	end
	FighterFx.cleave(ctx.spot, ctx.def.attack.radius, heavy, ctx.mine, hits, ctx.color)
	CombatEvents.hero(event, ctx.from, 0, if heavy then 2 else 0.9, ctx.mine)
	if heavy then
		MonsterView.stagger(ctx.spot, ctx.def.attack.radius * STAGGER)
	end
	Sound.play(if heavy then "strike" elseif hits > 0 then "impact_heavy" else "impact")
end

function FighterView.skill(event, run)
	local ctx = context(event, run)
	if not ctx then
		return
	end
	local spec = ctx.def.skill
	local character = ctx.player.Character
	if character then
		AvatarPose.play(character, SKILLS[event.id])
	end
	if event.id == "Earthbreaker" then
		FighterFx.Earthbreaker(ctx.spot, spec.radius, ctx.mine, #event.targets)
		CombatEvents.hero(event, ctx.spot, 0, 2.4, ctx.mine)
		MonsterView.stagger(ctx.spot, spec.radius * STAGGER)
	else
		FighterFx.ArrowStorm(ctx.spot, spec.radius, ctx.mine)
	end
	Sound.play(`skill_{event.id}`)
end

function FighterView.rain(event, run)
	local ctx = context(event, run)
	if ctx then
		FighterFx.rain(ctx.spot, ctx.def.skill.radius, ctx.mine)
		CombatEvents.hero(event, ctx.spot + Vector3.new(0, 20, 0), 0.16, 0.5, ctx.mine)
		Sound.play("rain")
	end
end

function FighterView.down(event, run)
	local ctx = context(event, run)
	if ctx then
		FighterFx.down(ctx.spot, ctx.def.color, ctx.mine)
		local character = ctx.player.Character
		if character then
			AvatarPose.play(character, "beaten")
		end
		Sound.play(if ctx.mine then "leak" else "impact_heavy")
	end
end

function FighterView.up(event)
	local player = Players:GetPlayerByUserId(event.user)
	local root = rootOf(player)
	if root then
		AvatarPose.stop(root.Parent :: Model)
	end
	local def = player and Classes.defs[player:GetAttribute("Hero")]
	if root and def then
		FighterFx.up(root.Position - CHEST, def.color)
		Sound.play("possess")
	end
end

return FighterView
