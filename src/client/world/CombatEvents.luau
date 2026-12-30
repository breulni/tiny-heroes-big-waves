-- Turns the fight on the server into one readable blow at a time: swing, shot, impact, and only then the death.
-- The server decides hits at once; here a monster waits to fall until the projectile has arrived.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local HeroStats = require(Shared.HeroStats)
local HeroModels = require(Shared.models.HeroModels)
local Store = require(script.Parent.Parent.Store)
local Effects = require(script.Parent.Effects)
local HeroAttacks = require(script.Parent.HeroAttacks)
local HeroSpecials = require(script.Parent.HeroSpecials)
local HeroStrikes = require(script.Parent.HeroStrikes)
local HeroView = require(script.Parent.HeroView)
local MonsterView = require(script.Parent.MonsterView)
local Numbers = require(script.Parent.Numbers)
local Sound = require(script.Parent.Sound)

local CombatEvents = {}

local LONGEST_WAIT = 0.9 -- a dead monster never walks on longer than this
local FORM_SCALE = { 0.8, 0.95, 1.15, 1.7 }
-- How hard a hero knocks things over; from 0.5 on a corpse is thrown away.
local FORCE = {
	BakerBram = 0.45,
	FisherFinn = 0.2,
	BeeKeeperBea = 0,
	BlacksmithBerta = 0.4,
	GardenerGwen = 0.1,
	PiratePip = 0.7,
	WizardWisp = 0.25,
	DragonPupDodo = 0.1,
}
local BURNS = { BakerBram = true, DragonPupDodo = true }
-- Slow shots aim at where the monster will be, in seconds ahead.
local LEAD = { BakerBram = 0.45, PiratePip = 0.3 }
-- Share of a normal hit that a special deals, for the numbers on screen. Same factors as server/run/Combat.
local SPECIAL_FACTOR = {
	GiantLoaf = 5,
	BigCatch = 4,
	QueensSwarm = 2,
	AnvilDrop = 16,
	BrambleWall = 3,
	Broadside = 0.8,
	Thunderstorm = 3.5,
	Inferno = 5,
}
local NUMBER_GAP = 0.7
local STRIKE_FORCE = 2.2 -- lifts what survives off its feet
local STAGGER = 1.7 -- times the radius of a strike: how far the ground shakes

local blows = {} -- [monsterId] = { at, from, power, fire } of the blow that lands last
local numberAt = {}

local function targetsOf(ids, lead)
	local list = {}
	for _, id in ids do
		local target = MonsterView.target(id)
		if target then
			local monster = lead and MonsterView.get(id)
			if monster and monster.look and bit32.band(monster.flags, 2) == 0 then
				local ahead = monster.look * monster.def.speed * lead
				target.foot += ahead
				target.centre += ahead
			end
			table.insert(list, target)
		end
	end
	return list
end

local function context(event, run)
	local tower = run.towers[event.tower]
	local base = HeroView.position(event.tower)
	if not tower or not base then
		return nil
	end
	local stats = HeroStats.form(tower.heroId, tower.level, tower.trait)
	return {
		base = base,
		targets = targetsOf(event.targets, LEAD[tower.heroId]),
		form = tower.level,
		champion = tower.level == Heroes.CHAMPION,
		scale = FORM_SCALE[tower.level],
		radius = stats.splash,
		reach = stats.range,
		stats = stats,
	},
		tower
end

-- Remembers for every target when and from where the blow lands, and shows the hit then.
local function land(targets, first, step, from, power, fire)
	local now = Effects.clock()
	for i, target in targets do
		local wait = math.min(first + (i - 1) * step, LONGEST_WAIT)
		local known = blows[target.id]
		if not known or known.at < now + wait then
			blows[target.id] = { at = now + wait, from = from, power = power, fire = fire }
		end
		Effects.after(wait, function()
			MonsterView.hit(target.id, 0.5 + power * 0.5, from)
		end)
	end
end

local function number(target, amount, stats, driven, color, big, wait)
	local armor = target.def.armor
	if armor > 0 then
		amount *= (1 - armor * (1 - (stats.pierce or 0))) * (stats.armorBonus or 1)
	end
	if driven then
		amount *= Balance.DRIVE_DAMAGE or 1
	end
	Effects.after(wait, function()
		Numbers.damage(target.centre + Vector3.new(0, target.height * 0.4, 0), amount, color, big)
	end)
end

function CombatEvents.attack(event, run)
	local ctx, tower = context(event, run)
	if not ctx or #ctx.targets == 0 then
		return
	end
	local tip, wind, pace = HeroView.attack(event.tower, ctx.targets[1].foot)
	ctx.from, ctx.wind, ctx.pace = tip or ctx.base, wind, pace
	local heroId = tower.heroId
	local first, step = HeroAttacks.play(heroId, ctx)
	local power = FORCE[heroId] + (ctx.form - 1) * 0.13
	land(ctx.targets, first, step, ctx.base, power, BURNS[heroId])
	Effects.after(wind, function()
		Sound.play("attack_" .. heroId)
	end)
	Effects.after(first, function()
		Sound.play(if ctx.champion then "impact_heavy" else "impact")
	end)
	-- numbers only for blows that matter
	local now = os.clock()
	if (ctx.champion or heroId == "PiratePip") and now - (numberAt[event.tower] or 0) > NUMBER_GAP then
		numberAt[event.tower] = now
		local color = HeroModels.COLORS[heroId]
		number(ctx.targets[1], event.damage or ctx.stats.damage, ctx.stats, tower.driver, color, false, first)
	end
end

function CombatEvents.special(event, run)
	local ctx, tower = context(event, run)
	if not ctx then
		return
	end
	local special = Heroes.defs[tower.heroId].special
	ctx.reach *= 1.2
	local tip = HeroView.attack(event.tower, ctx.targets[1] and ctx.targets[1].foot)
	ctx.from, ctx.wind, ctx.pace = tip or ctx.base, 0, 1
	if #ctx.targets == 0 then
		return
	end
	local first, step = HeroSpecials.play(special.id, ctx)
	Sound.play("charge")
	Effects.after(first, function()
		Sound.play("special_" .. special.id)
	end)
	land(ctx.targets, first, step, ctx.base, 1.3, BURNS[tower.heroId])
	local color = HeroModels.COLORS[tower.heroId]
	local amount = event.damage or ctx.stats.damage * SPECIAL_FACTOR[special.id]
	for i, target in ctx.targets do
		if i > 4 then
			break
		end
		number(target, amount, ctx.stats, tower.driver, color, true, first + (i - 1) * step)
	end
end

function CombatEvents.strike(event, run)
	local ctx, tower = context(event, run)
	if not ctx then
		return
	end
	local spot = run.origin + Vector3.new(event.x, 0, event.z)
	local mine = Store.get("possess") == event.tower
	local _, wind = HeroView.attack(event.tower)
	-- the blow has to answer the button, so hardly any wind up
	wind = math.min(wind, 0.12)
	local color = HeroModels.COLORS[tower.heroId]
	Effects.after(wind, function()
		HeroStrikes.play(tower.heroId, ctx.base, spot, event.radius, color, mine, #event.targets)
		Sound.play("strike")
		MonsterView.stagger(spot, event.radius * STAGGER)
	end)
	land(ctx.targets, wind, 0, ctx.base, STRIKE_FORCE, BURNS[tower.heroId])
	if mine then
		local amount = event.damage or ctx.stats.damage / ctx.stats.interval * Balance.STRIKE_POWER
		for i, target in ctx.targets do
			if i <= 5 then
				number(target, amount, ctx.stats, true, color, true, wind)
			end
		end
	end
end

-- Seconds until the blow that belongs to this event batch lands on a monster.
function CombatEvents.wait(id: number): number
	local blow = blows[id]
	return if blow then math.max(0, blow.at - Effects.clock()) else 0
end

function CombatEvents.death(event)
	local blow = blows[event.id]
	local wait = CombatEvents.wait(event.id)
	blows[event.id] = nil
	Effects.after(wait, function()
		local how = { from = blow and blow.from, power = blow and blow.power or 0, fire = blow and blow.fire }
		local target, last = MonsterView.remove(event.id, how)
		if not target then
			return
		end
		if target.boss then
			Sound.play("boss_fall")
			Effects.after(last, function()
				Sound.play("boss_blast")
			end)
		else
			Sound.play(if how.fire then "burn" else "death")
		end
		Effects.after(last, function()
			Numbers.coins(target.foot, event.coins)
			Sound.play("coin")
		end)
	end)
end

function CombatEvents.reset()
	blows, numberAt = {}, {}
end

return CombatEvents
