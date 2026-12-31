-- Fails when a description in manifest.luau holds a risky word: lune run tools/models/check
local process = require("@lune/process")
local manifest = require("./manifest")
local safety = require("./safety")
local bad = 0
for key, entry in manifest do
	local word = safety(entry[1])
	if word then
		bad += 1
		print(key, word)
	end
end
print(bad, "risky descriptions")
process.exit(if bad == 0 then 0 else 1)
