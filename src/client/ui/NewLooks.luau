-- Tells the player about a look the moment it is earned, and remembers which ones were not looked at yet.
-- Store "newLooks" = { [lookId or skinId] = true }
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Looks = require(Shared.config.Looks)
local Wardrobe = require(Shared.Wardrobe)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)

local NewLooks = {}

local known: { [string]: boolean }?

local function onProfile(profile)
	if not profile or not profile.stats then
		return
	end
	local earned = {}
	for _, id in Wardrobe.earned(profile) do
		earned[id] = true
	end
	local before = known
	known = earned
	if not before then
		return -- whatever was earned in an earlier visit is no news
	end
	local fresh, names, skins = table.clone(Store.get("newLooks") or {}), {}, 0
	for id in earned do
		if not before[id] then
			fresh[id] = true
			if Looks.defs[id] then
				table.insert(names, Looks.defs[id].name)
			else
				skins += 1
			end
		end
	end
	if #names + skins == 0 then
		return
	end
	Store.set("newLooks", fresh)
	Sound.play("reward")
	if #names > 0 then
		Toast.show(
			if #names > 2 then `{#names} new looks!` else `New look: {table.concat(names, ", ")}!`,
			Kit.colors.purple
		)
	end
	if skins > 0 then
		Toast.show(
			`{skins} new skin{if skins > 1 then "s" else ""} for your defenders or crystal!`,
			Kit.colors.purple
		)
	end
end

-- hero = the looks of the player's own hero, otherwise the skins of defenders and crystal
function NewLooks.any(hero: boolean): boolean
	for id in Store.get("newLooks") or {} do
		if (Looks.defs[id] ~= nil) == hero then
			return true
		end
	end
	return false
end

-- The player has seen these.
function NewLooks.seen(hero: boolean)
	local left, changed = {}, false
	for id in Store.get("newLooks") or {} do
		if (Looks.defs[id] ~= nil) == hero then
			changed = true
		else
			left[id] = true
		end
	end
	if changed then
		Store.set("newLooks", left)
	end
end

function NewLooks.start()
	Store.observe("profile", onProfile)
end

return NewLooks
