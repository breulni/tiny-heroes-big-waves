-- The avatars of players while they fight: swings, and what every blow and skill looks like when the server says so.
-- Your own swing starts at the press of the button; what it hits follows a moment later.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local CombatEvents = require(script.Parent.CombatEvents)
local Effects = require(script.Parent.Effects)
local FighterFx = require(script.Parent.FighterFx)
local HeroMoments = require(script.Parent.HeroMoments)
local MonsterView = require(script.Parent.MonsterView)
local Sound = require(script.Parent.Sound)

local FighterView = {}

-- Animations that ship with Roblox, for both kinds of avatar.
local ANIMATIONS = {
	[Enum.HumanoidRigType.R15] = { slash = "rbxassetid://522635514", lunge = "rbxassetid://522638767" },
	[Enum.HumanoidRigType.R6] = { slash = "rbxassetid://129967390", lunge = "rbxassetid://129967478" },
}
-- per class and step: the animation, its speed, and the light behind the weapon
local MOVES = {
	Warrior = {
		{ clip = "slash", rate = 1.9, arc = { roll = 0.5, from = 1.9, to = -1.5, time = 0.12, size = 1.25 } },
		{
			clip = "slash",
			rate = 1.9,
			arc = { roll = -0.35, from = -1.9, to = 1.6, time = 0.12, size = 1.25 },
		},
		{
			clip = "lunge",
			rate = 1.3,
			arc = { front = true, roll = 0, from = -1.4, to = 1.5, time = 0.14, size = 1.45 },
		},
	},
	Ranger = {
		{ clip = "lunge", rate = 2.4 },
		{ clip = "lunge", rate = 2.4 },
		{ clip = "lunge", rate = 1.8 },
	},
}
local HEIGHT = 6.4 -- of an avatar with its helmet, for the arcs
local CHEST = Vector3.new(0, 2.6, 0)
local STAGGER = 1.4

local tracks = {} -- [character] = { [clip] = AnimationTrack }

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

local function track(character: Model, clip: string): AnimationTrack?
	local known = tracks[character]
	if not known then
		known = {}
		tracks[character] = known
		character.Destroying:Connect(function()
			tracks[character] = nil
		end)
	end
	if not known[clip] then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if not humanoid or not animator then
			return nil
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = ANIMATIONS[humanoid.RigType][clip]
		local new = animator:LoadAnimation(animation)
		new.Priority = Enum.AnimationPriority.Action2
		new.Looped = false
		known[clip] = new
	end
	return known[clip]
end

-- The swing itself. The animation of another player arrives by itself, so for them only the light is drawn.
function FighterView.swing(player: Player, classId: string, step: number)
	local character, root = player.Character, rootOf(player)
	local move = MOVES[classId] and MOVES[classId][step]
	if not character or not root or not move then
		return
	end
	if player == Players.LocalPlayer then
		local clip = track(character, move.clip)
		if clip then
			clip:Play(0.04, 1, move.rate)
		end
	end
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
		HeroMoments.arc(view, move.arc, Classes.defs[classId].color, 1)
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
	if not ctx.mine then
		FighterView.swing(ctx.player, ctx.classId, event.step)
	end
	local hits = #event.targets
	if ctx.classId == "Ranger" then
		local last = MonsterView.target(event.targets[hits])
		local to = if last then last.centre else ctx.spot + CHEST
		local from = ctx.from + (to - ctx.from).Unit * 2
		local seconds = FighterFx.flight(from, to)
		FighterFx.arrow(from, to, heavy, ctx.mine)
		local targets = CombatEvents.hero(event, ctx.from, seconds, if heavy then 1.1 else 0.45, ctx.mine)
		Effects.after(seconds, function()
			for _, target in targets do
				FighterFx.arrowHit(target.centre, heavy)
			end
			if hits > 0 then
				Sound.play("impact")
			end
		end)
		return
	end
	FighterFx.cleave(ctx.spot, ctx.def.attack.radius, heavy, ctx.mine, hits)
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
	if ctx.mine then
		local character = ctx.player.Character
		local clip = character and track(character, "lunge")
		if clip then
			clip:Play(0.04, 1, 1)
		end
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
		Sound.play(if ctx.mine then "leak" else "impact_heavy")
	end
end

function FighterView.up(event)
	local player = Players:GetPlayerByUserId(event.user)
	local root = rootOf(player)
	local def = player and Classes.defs[player:GetAttribute("Hero")]
	if root and def then
		FighterFx.up(root.Position - CHEST, def.color)
		Sound.play("possess")
	end
end

return FighterView
