-- The avatars of players while they fight: swings, and what every blow and skill looks like when the server says so.
-- Your own swing starts at the press of the button; what it hits follows a moment later.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Classes = require(Shared.config.Classes)
local Finishes = require(Shared.config.Finishes)
local Wardrobe = require(Shared.Wardrobe)
local Store = require(script.Parent.Parent.Store)
local AvatarPose = require(script.Parent.AvatarPose)
local CombatEvents = require(script.Parent.CombatEvents)
local Effects = require(script.Parent.Effects)
local FighterFx = require(script.Parent.FighterFx)
local Glance = require(script.Parent.Glance)
local HeroMoments = require(script.Parent.HeroMoments)
local HitStop = require(script.Parent.HitStop)
local MonsterView = require(script.Parent.MonsterView)
local Shake = require(script.Parent.Shake)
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
	staff = { { pose = "cast" }, { pose = "castBack" }, { pose = "castBig" } },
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
	orb = "staff",
	brazier = "staff",
	moon = "staff",
	prism = "staff",
	trident = "staff",
}
local STANDARD = { Warrior = "sword", Paladin = "hammer", Mage = "staff", Ranger = "bow" }
local SKILLS = { Earthbreaker = "quake", HolyGround = "quake", Meteor = "summon", ArrowStorm = "volley" }
local HEIGHT = 6.4 -- of an avatar with its helmet, for the arcs
local CHEST = Vector3.new(0, 2.6, 0)
local STAGGER = 1.4
local HEAVY_ARC = 1.4 -- the third blow sweeps this much wider
local heavyArcs = {} -- [arc] = its wider copy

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
	local def = Wardrobe.visible(player:GetAttribute("HeroWeapon"))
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
	if player == Players.LocalPlayer then
		HitStop.swung()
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
		local arc = move.arc
		if step == Classes.COMBO then
			if not heavyArcs[arc] then
				local wide = table.clone(arc)
				wide.size *= HEAVY_ARC
				wide.time *= 1.15
				heavyArcs[arc] = wide
			end
			arc = heavyArcs[arc]
		end
		HeroMoments.arc(view, arc, color, 1)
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

-- What the own hero feels when a blow lands, in the same frame: the swing holds, and a heavy one sounds deeper
-- and shoves the camera the way the blow went.
local function feel(stop: number, heavy: boolean, way: Vector3)
	HitStop.body(stop)
	if heavy then
		Sound.play("blow_heavy")
		if Store.get("fighting") then
			Shake.kick(way * Vector3.new(1, 0, 1), 1)
		end
	end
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
	local landed = ctx.mine and hits > 0
	local stop = if landed then HitStop.length(heavy) else 0
	if ctx.classId == "Mage" then
		local centre = ctx.spot + CHEST
		local from = ctx.from + (centre - ctx.from).Unit * 2.4 + Vector3.new(0, 1.4, 0)
		local seconds = FighterFx.flight(from, centre) * 1.6
		FighterFx.bolt(from, centre, heavy, ctx.mine, ctx.color)
		CombatEvents.hero(event, centre, seconds, if heavy then 1.6 else 0.7, ctx.mine, stop)
		Effects.after(seconds, function()
			if landed then
				feel(stop, heavy, centre - from)
			end
			FighterFx.boltHit(centre, ctx.def.attack.radius, heavy, ctx.mine, hits, ctx.color)
			Sound.play(if heavy then "burst" else "impact")
		end)
		return
	end
	if ctx.classId == "Ranger" then
		local last = MonsterView.target(event.targets[hits])
		local to = if last then last.centre else ctx.spot + CHEST
		local from = ctx.from + (to - ctx.from).Unit * 2
		local seconds = FighterFx.flight(from, to)
		FighterFx.arrow(from, to, heavy, ctx.mine, ctx.color)
		local targets =
			CombatEvents.hero(event, ctx.from, seconds, if heavy then 1.1 else 0.45, ctx.mine, stop)
		Effects.after(seconds, function()
			for i, target in targets do
				FighterFx.arrowHit(target.centre, heavy, ctx.color, ctx.mine and i == 1)
			end
			if landed then
				feel(stop, heavy, to - from)
			end
			if hits > 0 then
				Sound.play("impact")
			end
		end)
		return
	end
	FighterFx.cleave(ctx.spot, ctx.def.attack.radius, heavy, ctx.mine, hits, ctx.color)
	CombatEvents.hero(event, ctx.from, 0, if heavy then 2 else 0.9, ctx.mine, stop)
	if landed then
		local root = rootOf(ctx.player)
		feel(stop, heavy, if root then root.CFrame.LookVector else ctx.spot - ctx.from)
	end
	if heavy then
		MonsterView.stagger(ctx.spot, ctx.def.attack.radius * STAGGER)
		if ctx.classId == "Paladin" then
			FighterFx.smite(ctx.spot, ctx.color)
		end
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
		if ctx.mine then
			HitStop.swung()
		end
	end
	if ctx.mine then
		Glance.at(ctx.spot)
	end
	if event.id == "Earthbreaker" then
		FighterFx.Earthbreaker(ctx.spot, spec.radius, ctx.mine, #event.targets)
		local stop = if ctx.mine and #event.targets > 0 then HitStop.length(true) else 0
		CombatEvents.hero(event, ctx.spot, 0, 2.4, ctx.mine, stop)
		HitStop.body(stop)
		MonsterView.stagger(ctx.spot, spec.radius * STAGGER)
	elseif event.id == "Meteor" then
		FighterFx.meteorFalls(ctx.spot, spec.radius, spec.wait, ctx.mine)
	else
		FighterFx[event.id](ctx.spot, spec.radius, ctx.mine)
	end
	Sound.play(`skill_{event.id}`)
end

-- What keeps happening on a spot: arrows, holy ground, a meteor that lands, an aftershock.
function FighterView.rain(event, run)
	local ctx = context(event, run)
	if not ctx then
		return
	end
	local radius, hits = ctx.def.skill.radius, #event.targets
	if event.id == "Meteor" then
		FighterFx.meteorLands(ctx.spot, radius, ctx.mine, hits)
		local stop = if ctx.mine and hits > 0 then HitStop.length(true) else 0
		CombatEvents.hero(event, ctx.spot, 0, 2.6, ctx.mine, stop)
		MonsterView.stagger(ctx.spot, radius * STAGGER)
		Sound.play("skill_Earthbreaker")
		if (event.left or 0) > 0 then
			FighterFx.meteorFalls(ctx.spot, radius, 0.8, ctx.mine)
		end
	elseif event.id == "HolyGround" then
		FighterFx.holyBeat(ctx.spot, radius)
		CombatEvents.hero(event, ctx.spot, 0, 0.2, ctx.mine)
	elseif event.id == "Earthbreaker" then
		FighterFx.Earthbreaker(ctx.spot, radius, ctx.mine, hits)
		CombatEvents.hero(event, ctx.spot, 0, 1.6, ctx.mine)
		Sound.play("skill_Earthbreaker")
	else
		FighterFx.rain(ctx.spot, radius, ctx.mine)
		CombatEvents.hero(event, ctx.spot + Vector3.new(0, 20, 0), 0.16, 0.5, ctx.mine)
		Sound.play("rain")
	end
end

function FighterView.saved(event, run)
	local ctx = context(event, run)
	if ctx then
		FighterFx.saved(ctx.spot, ctx.mine)
		Sound.play("possess")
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
