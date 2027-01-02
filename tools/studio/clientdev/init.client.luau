-- Studio only: lets a test script reach the live client modules through ReplicatedStorage.ClientDev.
if not game:GetService("RunService"):IsStudio() then
	return
end
local client = script.Parent:WaitForChild("Client")
local bindable = Instance.new("BindableFunction")
bindable.Name = "ClientDev"
-- ("Store", "get", "run") calls require(client.Store).get("run"); paths use dots: "world.Possess"
bindable.OnInvoke = function(path, name, ...)
	if script:FindFirstChild(path) then
		return require(script[path])[name](...)
	end
	local module = client
	for part in string.gmatch(path, "[^.]+") do
		module = module[part]
	end
	return require(module)[name](...)
end
bindable.Parent = game:GetService("ReplicatedStorage")
