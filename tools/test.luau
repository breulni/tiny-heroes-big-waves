-- Unit test runner: lune run tools/test [filter]
local process = require("@lune/process")
local Loader = require("./loader")
local env = Loader.new(".")
local filter = process.args[1]

local function show(v)
	return if type(v) == "string" then string.format("%q", v) else tostring(v)
end
local function same(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local expect = {
	equal = function(a, b)
		if a ~= b then
			error(`expected {show(b)}, got {show(a)}`, 2)
		end
	end,
	truthy = function(v)
		if not v then
			error(`expected truthy, got {show(v)}`, 2)
		end
	end,
	falsy = function(v)
		if v then
			error(`expected falsy, got {show(v)}`, 2)
		end
	end,
	near = function(a, b, tol)
		if type(a) ~= "number" or math.abs(a - b) > (tol or 1e-6) then
			error(`expected {b}, got {show(a)}`, 2)
		end
	end,
	throws = function(fn)
		if pcall(fn) then
			error("expected an error", 2)
		end
	end,
	deepEqual = function(a, b)
		if not same(a, b) then
			error("tables differ", 2)
		end
	end,
}

local passed, failed = 0, 0
for _, module in env.tests:GetChildren() do
	if module:IsA("ModuleScript") and (not filter or string.find(module.Name, filter, 1, true)) then
		local t = { expect = expect }
		function t.test(name, fn)
			local ok, err = xpcall(fn, function(e)
				return tostring(e) .. "\n" .. debug.traceback()
			end)
			if ok then
				passed += 1
			else
				failed += 1
				print(`[FAIL] {module.Name} > {name}\n   {err}`)
			end
		end
		local ok, err = pcall(function()
			env.require(module)(t)
		end)
		if not ok then
			failed += 1
			print(`[FAIL] {module.Name} could not run: {err}`)
		end
	end
end
print(`{passed} passed, {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
