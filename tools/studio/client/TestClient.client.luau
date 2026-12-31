-- Studio multiplayer test, client half. Does exactly what the server half asks, through the real remotes.
-- Never part of the game: tools/studio is only pushed into Studio for a test session.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")
local channel = ReplicatedStorage:WaitForChild("TestChannel", 10)
if not channel then
	return
end

local seen =
	{ runs = 0, spawns = 0, snapshots = 0, results = 0, blows = 0, run = nil, result = nil, errors = {} }
local remotes = ReplicatedStorage:WaitForChild("Remotes")
remotes.Push.OnClientEvent:Connect(function(name, data)
	if name == "run" then
		seen.runs += 1
		seen.run = data
	elseif name == "result" then
		seen.result = data
		if data then
			seen.results += 1
		end
	elseif name == "events" then
		for _, event in data do
			if event.t == "spawn" then
				seen.spawns += 1
			elseif event.t == "blow" or event.t == "skill" or event.t == "rain" then
				seen.blows += 1
			end
		end
	end
end)
remotes.Snapshot.OnClientEvent:Connect(function()
	seen.snapshots += 1
end)
game:GetService("LogService").MessageOut:Connect(function(message, kind)
	-- Studio's own CoreGui logs errors for the fake test accounts.
	if
		kind == Enum.MessageType.MessageError
		and not string.find(message, "TexturePack")
		and not string.find(message, "[Roblox]", 1, true)
	then
		table.insert(seen.errors, message)
	end
end)

channel.OnClientInvoke = function(command, a, b)
	if command == "request" then
		return remotes.Request:InvokeServer(a, b)
	elseif command == "report" then
		local monsters = workspace:FindFirstChild("Monsters")
		local heroes = workspace:FindFirstChild("Heroes")
		return {
			spawns = seen.spawns,
			snapshots = seen.snapshots,
			results = seen.results,
			blows = seen.blows,
			errors = seen.errors,
			inRun = seen.run ~= nil,
			phase = seen.run and seen.run.phase,
			leader = seen.run and seen.run.leader,
			coins = seen.run and seen.run.coins,
			players = seen.run and #seen.run.players,
			drawnMonsters = monsters and #monsters:GetChildren() or 0,
			drawnHeroes = heroes and #heroes:GetChildren() or 0,
		}
	elseif command == "gear" then
		-- what this client sees of the gear of another player
		local other = Players:GetPlayerByUserId(a)
		local gear = other and other.Character and other.Character:FindFirstChild("HeroGear")
		local weapon = gear and gear:FindFirstChild("Weapon")
		return {
			weapon = weapon and weapon.ClassName,
			cape = gear ~= nil and #gear:GetChildren() > 5,
			look = other ~= nil and other:GetAttribute("HeroWeapon") == "Warrior_KnightsSword",
		}
	elseif command == "walk" or command == "teleport" then
		-- a = east, b = south, in studs: from here for walking, from the middle of the arena for a teleport
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and command == "walk" then
			character.Humanoid:MoveTo(root.Position + Vector3.new(a, 0, b))
		elseif root and seen.run then
			local origin = seen.run.origin
			character:PivotTo(CFrame.new(origin.X + a, root.Position.Y, origin.Z + b))
		end
		return true
	elseif command == "watch" then
		-- how far the joints of another avatar move while it runs and attacks, as this client sees it
		local other = Players:GetPlayerByUserId(a)
		local character = other and other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return nil
		end
		local ends = {}
		local function note(name, value)
			ends[name] = ends[name] or { value, value }
			ends[name][1], ends[name][2] = math.min(ends[name][1], value), math.max(ends[name][2], value)
		end
		local from = os.clock()
		while os.clock() - from < b do
			game:GetService("RunService").RenderStepped:Wait()
			local function at(part)
				return root.CFrame:PointToObjectSpace(character[part].Position)
			end
			note("stride", at("LeftFoot").Z - at("RightFoot").Z)
			note("hand", at("RightHand").Y)
		end
		return { stride = ends.stride[2] - ends.stride[1], hand = ends.hand[2] - ends.hand[1] }
	elseif command == "leaveTest" then
		task.delay(0.1, function()
			StudioTestService:LeaveTest()
		end)
		return true
	end
	return nil
end
