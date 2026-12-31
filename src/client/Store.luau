-- Tiny observable store. The server's pushes land here and every screen listens.
-- Keys: "profile", "lobby", "run", "result", "screen", "selection", "fighting" (see docs/ARCHITECTURE.md).
local Store = {}
local values = {}
local listeners = {}

function Store.get(key)
	return values[key]
end

function Store.set(key, value)
	values[key] = value
	for _, fn in table.clone(listeners[key] or {}) do
		task.spawn(fn, value)
	end
end

-- Calls fn now with the current value (may be nil) and again on every change. Returns a disconnect function.
function Store.observe(key, fn)
	listeners[key] = listeners[key] or {}
	table.insert(listeners[key], fn)
	task.spawn(fn, values[key])
	return function()
		local index = table.find(listeners[key], fn)
		if index then
			table.remove(listeners[key], index)
		end
	end
end

return Store
