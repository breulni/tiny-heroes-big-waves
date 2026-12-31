-- Studio multiplayer test, client half. Does exactly what the server half asks, through the real remotes.
-- Never part of the game: tools/studio is only pushed into Studio for a test session.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")
local channel = ReplicatedStorage:WaitForChild("TestChannel", 10)
if not channel then
	return
end

local seen =
	{ runs = 0, spawns = 0, snapshots = 0, results = 0, driven = 0, run = nil, result = nil, errors = {} }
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
			end
		end
	end
end)
remotes.Snapshot.OnClientEvent:Connect(function(data)
	seen.snapshots += 1
	seen.driven = math.max(seen.driven, buffer.readu8(data, 3 + buffer.readu8(data, 2) * 6))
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
			drivenSeen = seen.driven,
			errors = seen.errors,
			inRun = seen.run ~= nil,
			phase = seen.run and seen.run.phase,
			leader = seen.run and seen.run.leader,
			coins = seen.run and seen.run.coins,
			players = seen.run and #seen.run.players,
			drawnMonsters = monsters and #monsters:GetChildren() or 0,
			drawnHeroes = heroes and #heroes:GetChildren() or 0,
		}
	elseif command == "steer" then
		remotes.Steer:FireServer(a, b)
		return true
	elseif command == "leaveTest" then
		task.delay(0.1, function()
			StudioTestService:LeaveTest()
		end)
		return true
	end
	return nil
end
