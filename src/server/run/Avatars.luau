-- The avatar of a player during a run: it wears the armor of the class, runs at the speed of the class and tells the
-- simulation where it is. Health travels as attributes on the player, so every client can show it.
--   Hero = class id, HeroWeapon = look id of the weapon, HeroHealth = 0..1, HeroDown = true while knocked out
local StarterPlayer = game:GetService("StarterPlayer")
local Shared = game:GetService("ReplicatedStorage").Shared
local Gear = require(Shared.models.Gear)

local Avatars = {}

local SIZE = 1.48 -- a hero of the players stands a head above the horde

local function rootOf(player: Player?): BasePart?
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Avatars.dress(run, player: Player)
	local fighter = run.sim.fighters[player.UserId]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not fighter or not humanoid then
		return
	end
	local look = run.sim.players[player.UserId].loadout.look
	player:SetAttribute("HeroWeapon", look and look.weapon)
	player:SetAttribute("Hero", fighter.classId)
	humanoid.WalkSpeed = fighter.class.speed
	character:ScaleTo(SIZE)
	Gear.wear(character, fighter.classId, look)
	local root = rootOf(player)
	if root then
		root.Anchored = fighter.downLeft > 0
	end
end

-- In the lobby everybody can see what you wear.
function Avatars.parade(player: Player, classId: string, look)
	local character = player.Character
	if character and character:FindFirstChild("Head") and not player:GetAttribute("Hero") then
		Gear.wear(character, classId, look)
	end
end

function Avatars.undress(player: Player)
	for _, name in { "Hero", "HeroWeapon", "HeroHealth", "HeroDown" } do
		player:SetAttribute(name, nil)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid then
		Gear.remove(character)
		character:ScaleTo(1)
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed
	end
	Avatars.up(player)
end

function Avatars.read(run)
	for userId, player in run.members do
		local root = rootOf(player)
		if root and not root.Anchored then
			local at, look = root.Position - run.origin, root.CFrame.LookVector
			run.sim:walk(userId, at.X, at.Z, look.X, look.Z)
		end
	end
end

function Avatars.show(run)
	for userId, player in run.members do
		local fighter = run.sim.fighters[userId]
		if fighter then
			-- whole percents: attributes only travel when they change
			player:SetAttribute("HeroHealth", math.ceil(fighter.hp / fighter.maxHp * 100) / 100)
			player:SetAttribute("HeroDown", fighter.downLeft > 0 or nil)
		end
	end
end

-- Knocked out: back to the start, and standing still there until the hero is on its feet again.
function Avatars.down(player: Player?, ground: CFrame)
	local root = rootOf(player)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and root then
		-- feet on the ground: an anchored avatar does not fall
		local height = root.Size.Y / 2 + humanoid.HipHeight
		character:PivotTo(ground + Vector3.new(0, height, 0))
		root.Anchored = true
	end
end

function Avatars.up(player: Player?)
	local root = rootOf(player)
	if root then
		root.Anchored = false
	end
end

return Avatars
