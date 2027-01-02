-- What the server's ids mean: the character of a wave and the rule of a map on a harder difficulty. Both configs
-- are read carefully, so a screen without them simply shows nothing extra.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Monsters = require(Shared.config.Monsters)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local RunInfo = {}

local function optional(name: string): any
	local module = Shared:WaitForChild("config"):FindFirstChild(name)
	if not module then
		return nil
	end
	local ok, result = pcall(require, module)
	return if ok and type(result) == "table" then result else nil
end

local WaveKinds = optional("WaveKinds")
local Rules = optional("Rules")

-- Who answers a wave best: the icons and the word under them.
local ANSWERS = {
	hero = { icons = { "strike" }, text = "YOU", color = Kit.colors.crystal },
	defenders = { icons = { "tower" }, text = "DEFENDERS", color = Kit.colors.gold },
	both = { icons = { "strike", "tower" }, text = "BOTH", color = Kit.colors.text },
}
local RULE_ICONS = { roots = "roots", sandstorm = "storm", shift = "leave" }

export type Wave = { name: string, tip: string, answer: string }

-- The final boss wave is named after its boss, which the preview knows.
function RunInfo.wave(id: string?, preview: { any }?): Wave?
	if not id or not WaveKinds then
		return nil
	end
	local entry = (WaveKinds.defs or WaveKinds)[id]
	if type(entry) ~= "table" then
		return nil
	end
	local name = entry.name
	if id == "final" then
		for _, item in preview or {} do
			local def = Monsters[item.monster]
			if def and def.boss then
				name = def.name
			end
		end
	end
	if type(name) ~= "string" then
		return nil
	end
	return { name = name, tip = entry.tip or "", answer = entry.answer or "both" }
end

-- { id, name, text, strong } or nil. Normal and Endless have no rule.
function RunInfo.rule(mapId: string?, difficultyId: string?): any
	if not mapId or not difficultyId or not Rules or not Rules.of then
		return nil
	end
	local ok, rule = pcall(Rules.of, mapId, difficultyId)
	return if ok and type(rule) == "table" and rule.name then rule else nil
end

function RunInfo.ruleIcon(id: string?): string
	return RULE_ICONS[id or ""] or "skull"
end

-- Sword = you, tower = your defenders, both = both. props are Frame properties; the picture fills the top and the
-- word the bottom 18 design pixels.
function RunInfo.sign(answer: string, iconSize: number, props: Kit.Props): Frame
	local look = ANSWERS[answer] or ANSWERS.both
	local p: Kit.Props = {
		Name = "Answer",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(math.max(#look.icons * iconSize, 88), iconSize + 18),
	}
	for key, value in props do
		p[key] = value
	end
	local frame = Kit.make("Frame", p)
	for index, name in look.icons do
		Icons.create(name, iconSize, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, (index - (#look.icons + 1) / 2) * iconSize, 0, 0),
			ZIndex = 3,
			Parent = frame,
		})
	end
	Kit.label({
		Text = look.text,
		FontFace = Kit.fontBold,
		TextSize = 17,
		TextColor3 = look.color,
		TextWrapped = false,
		Position = UDim2.fromOffset(0, iconSize),
		Size = UDim2.new(1, 0, 0, 18),
		ZIndex = 3,
		Parent = frame,
	})
	return frame
end

-- The icons alone, for a single line of text.
function RunInfo.icons(answer: string): { string }
	return (ANSWERS[answer] or ANSWERS.both).icons
end

return RunInfo
