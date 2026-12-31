-- What levels, talents and gear make of a hero. Pure: the server decides with it, the client shows the same numbers.
-- Build.class(data, classId) returns the class as in config/Classes with the bonuses worked in, so everything that
-- fights with `fighter.class` gets them by itself.
local Classes = require(script.Parent.config.Classes)
local Items = require(script.Parent.config.Items)
local Talents = require(script.Parent.config.Talents)

local Build = {}

local XP_FIRST, XP_STEP = 100, 60

-- Experience from this level to the next, nil at the top.
function Build.xpFor(level: number): number?
	return if level >= Talents.MAX_LEVEL then nil else XP_FIRST + XP_STEP * (level - 1)
end

-- level, experience inside that level, experience the level needs (nil at the top)
function Build.level(xp: number): (number, number, number?)
	local level = 1
	local need = Build.xpFor(level)
	while need and xp >= need do
		xp -= need
		level += 1
		need = Build.xpFor(level)
	end
	return level, xp, need
end

local function of(data, classId)
	return data.builds and data.builds[classId] or {}
end

function Build.xp(data, classId: string): number
	return of(data, classId).xp or 0
end

function Build.points(data, classId: string): (number, number)
	local spent = 0
	for _, rank in of(data, classId).talents or {} do
		spent += rank
	end
	local total = Build.level(Build.xp(data, classId)) - 1
	return total - spent, total
end

function Build.rank(data, classId: string, talentId: string): number
	local talents = of(data, classId).talents
	return talents and talents[talentId] or 0
end

local function inBranch(data, classId, index, above: number): number
	local total = 0
	for row, talent in Talents.trees[classId][index].talents do
		if row < above then
			total += Build.rank(data, classId, talent.id)
		end
	end
	return total
end

-- Is the row of this talent open?
function Build.isOpen(data, classId: string, talentId: string): boolean
	local found = Talents.find[classId][talentId]
	return inBranch(data, classId, found.branch, found.row) >= Talents.NEED[found.row]
end

function Build.itemLevel(data, itemId: string): number
	return data.items and data.items[itemId] or 0
end

-- The item in this slot, only when it is really owned and fits.
function Build.worn(data, classId: string, slot: string): string?
	local id = of(data, classId)[slot]
	local def = id and Items.defs[id]
	if
		not def
		or def.slot ~= slot
		or (def.class and def.class ~= classId)
		or Build.itemLevel(data, id) < 1
	then
		return nil
	end
	return id
end

function Build.itemMod(itemId: string, level: number): { [string]: number }
	local mod = {}
	for key, value in Items.defs[itemId].mod do
		mod[key] = value * (1 + Items.PER_LEVEL * (math.max(level, 1) - 1))
	end
	return mod
end

-- All bonuses together.
function Build.mods(data, classId: string): { [string]: number }
	local mods = {}
	local function add(mod, times)
		for key, value in mod do
			mods[key] = (mods[key] or 0) + value * times
		end
	end
	for talentId, rank in of(data, classId).talents or {} do
		local found = Talents.find[classId][talentId]
		if found then
			add(found.talent.mod, math.min(rank, found.talent.max))
		end
	end
	for _, slot in Items.SLOTS do
		local id = Build.worn(data, classId, slot)
		if id then
			add(Build.itemMod(id, Build.itemLevel(data, id)), 1)
		end
	end
	return mods
end

function Build.class(data, classId: string)
	local base = Classes.defs[classId]
	local mods = Build.mods(data, classId)
	if not base.open or not next(mods) then
		return base
	end
	local function more(key: string): number
		return 1 + (mods[key] or 0)
	end
	local def = table.clone(base)
	local attack, skill = table.clone(base.attack), table.clone(base.skill)
	def.attack, def.skill, def.mods = attack, skill, mods
	def.health = math.floor(base.health * more("health") + 0.5)
	def.speed = base.speed * more("speed")
	attack.power = base.attack.power * more("power")
	attack.heavy = base.attack.heavy * more("heavy")
	attack.reach = base.attack.reach * more("reach")
	if attack.radius then
		attack.radius = base.attack.radius * more("radius")
	end
	if attack.hold then
		attack.hold = base.attack.hold + (mods.hold or 0)
	end
	skill.power = base.skill.power * more("skillPower")
	skill.radius = base.skill.radius * more("skillRadius")
	skill.cooldown = base.skill.cooldown * (1 - (mods.cooldown or 0))
	if skill.hold then
		skill.hold = base.skill.hold + (mods.skillHold or 0)
	end
	if skill.pulses then
		skill.pulses = base.skill.pulses + (mods.pulses or 0)
	end
	if skill.slow then
		skill.slow = base.skill.slow + (mods.slow or 0)
	end
	if base.aura then
		def.aura = {
			radius = base.aura.radius * more("auraRadius"),
			bonus = base.aura.bonus + (mods.aura or 0),
			heal = mods.auraHeal,
		}
	end
	return def
end

local WORDS = {
	power = "damage",
	heavy = "third blow damage",
	health = "health",
	speed = "running speed",
	reach = "range",
	radius = "blow size",
	regen = "healing",
	skillPower = "skill damage",
	skillRadius = "skill size",
	boss = "damage to bosses",
	aura = "damage of nearby defenders",
	auraRadius = "size of your light",
}
local LESS = { armor = "damage taken", cooldown = "skill cooldown" }

-- "+6% damage", one line per bonus, always in the same order.
function Build.describe(mod: { [string]: number }): { string }
	local lines = {}
	for key, value in mod do
		local sign, word = "+", WORDS[key]
		if not word then
			sign, word = "-", LESS[key]
		end
		if word then
			local text = string.gsub(string.format("%.1f", value * 100), "%.0$", "")
			table.insert(lines, `{sign}{text}% {word}`)
		end
	end
	table.sort(lines)
	return lines
end

return Build
