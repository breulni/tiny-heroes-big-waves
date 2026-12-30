-- Runs game modules outside Roblox. Builds a fake instance tree from src/ and tests/ so
-- `require(script.Parent.X)` and `game:GetService(...)` work exactly like in Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local Loader = {}

local cache = {}
local gameShim

local nodeMeta
nodeMeta = {
	__index = function(self, key)
		local children = rawget(self, "_children")
		if children[key] then
			return children[key]
		end
		if key == "Parent" then
			return rawget(self, "_parent")
		end
		if key == "Name" then
			return rawget(self, "_name")
		end
		if key == "WaitForChild" or key == "FindFirstChild" then
			return function(_, name)
				return children[name]
			end
		end
		if key == "GetChildren" then
			return function()
				local list = {}
				for _, child in children do
					table.insert(list, child)
				end
				table.sort(list, function(a, b)
					return a.Name < b.Name
				end)
				return list
			end
		end
		if key == "IsA" then
			return function(_, class)
				return class == "ModuleScript" and rawget(self, "_path") ~= nil
			end
		end
		error(`{rawget(self, "_name")} has no child {key}`, 2)
	end,
}

local function node(name, parent, path)
	local self = setmetatable({ _name = name, _parent = parent, _path = path, _children = {} }, nodeMeta)
	if parent then
		rawget(parent, "_children")[name] = self
	end
	return self
end

local function mount(name, parent, dir)
	local self = node(name, parent, nil)
	for _, entry in fs.readDir(dir) do
		local full = dir .. "/" .. entry
		if fs.isDir(full) then
			mount(entry, self, full)
		else
			local base = string.match(entry, "^(.-)%.luau$")
			if base == "init" then
				rawset(self, "_path", full)
			elseif base and not string.match(base, "%.server$") and not string.match(base, "%.client$") then
				node(base, self, full)
			end
		end
	end
	return self
end

local function load(target)
	local path = rawget(target, "_path")
	assert(path, "not a module: " .. tostring(rawget(target, "_name")))
	if cache[path] == nil then
		local env = {
			script = target,
			game = gameShim,
			require = load,
			task = task,
			Color3 = roblox.Color3,
			Vector3 = roblox.Vector3,
			CFrame = roblox.CFrame,
			Enum = roblox.Enum,
			UDim2 = roblox.UDim2,
			UDim = roblox.UDim,
			Vector2 = roblox.Vector2,
			warn = function(...)
				print("[warn]", ...)
			end,
		}
		local fn = luau.load(luau.compile(fs.readFile(path)), { debugName = path, environment = env })
		cache[path] = { fn() }
	end
	return cache[path][1]
end

function Loader.new(root)
	local replicated = node("ReplicatedStorage")
	local server = node("ServerScriptService")
	local storage = node("ServerStorage")
	mount("Shared", replicated, root .. "/src/shared")
	mount("Server", server, root .. "/src/server")
	local tests = mount("UnitTest", storage, root .. "/tests")
	local services = { ReplicatedStorage = replicated, ServerScriptService = server, ServerStorage = storage }
	gameShim = {
		GetService = function(_, name)
			return services[name] or error("service not available in unit tests: " .. name, 2)
		end,
		ReplicatedStorage = replicated,
		ServerScriptService = server,
		ServerStorage = storage,
	}
	return { require = load, tests = tests, Shared = replicated.Shared, Server = server.Server }
end

return Loader
