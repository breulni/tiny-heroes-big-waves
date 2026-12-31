-- Words that a moderation filter can read as sexual, gory or demonic, also when nothing of the kind is meant.
-- On 30 December 2026 one refused description got the whole Roblox account blocked, so a description with any of
-- these is never sent. Describe armor and materials, never a body or a pose.
local WORDS = {
	"adult",
	"bare",
	"bath",
	"beaut",
	"beast",
	"bed",
	"belly",
	"bikini",
	"blood",
	"bondage",
	"boob",
	"boy",
	"breast",
	"busty",
	"butt",
	"child",
	"collar",
	"corset",
	"cute",
	"curvy",
	"demon",
	"devil",
	"empress",
	"erotic",
	"exposed",
	"female",
	"flesh",
	"full body",
	"girl",
	"goddess",
	"gore",
	"harness",
	"hip",
	"kneel",
	"lady",
	"leather strap",
	"legs apart",
	"lick",
	"lingerie",
	"lips",
	"love",
	"lying",
	"maiden",
	"male",
	"massage",
	"mother",
	"mouth",
	"muscular",
	"naked",
	"nude",
	"nipple",
	"pose for",
	"predator",
	"princess",
	"queen",
	"satan",
	"seduc",
	"sensual",
	"sexy",
	"shirtless",
	"skin",
	"slave",
	"sleek",
	"slim",
	"sorceress",
	"succubus",
	"teen",
	"tentacle",
	"thigh",
	"thong",
	"throat",
	"tight",
	"tongue",
	"torso",
	"torture",
	"undress",
	"wet",
	"whip",
	"woman",
	"women",
	"young",
}

-- Returns the first risky word in a description, or nil when it is safe to send.
return function(text: string): string?
	local lower = string.lower(text)
	-- a treasure chest is fine, a chest is not
	local plain = string.gsub(lower, "chests? of gold", "")
	plain = string.gsub(plain, "treasure chest", "")
	if string.find(plain, "chest", 1, true) then
		return "chest"
	end
	for _, word in WORDS do
		-- from the start of a word, so that "ship" is not read as "hip"
		if string.find(plain, "%f[%a]" .. word) then
			return word
		end
	end
	return nil
end
