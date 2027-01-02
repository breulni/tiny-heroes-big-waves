-- Numbers that pop out of the fight: coins for a kill and the damage of a big hit.
local Detail = require(script.Parent.Detail)
local Effects = require(script.Parent.Effects)

local Numbers = {}

local V3 = Vector3.new
local GOLD = Color3.fromRGB(255, 200, 84)
local MERGE_TIME, MERGE_DISTANCE = 0.35, 12
local LEAN_GAP = 0.1 -- seconds between small numbers on an old phone: each one is drawn by itself

local function short(n)
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(math.floor(n + 0.5))
end

local function pop(p, a, base, rise, text, color, size)
	p.CFrame = CFrame.new(base + V3(0, rise * (1 - (1 - a) ^ 2), 0))
	local gui = p.BillboardGui
	-- lands with a punch
	local punch = size * (1 + 0.9 * math.max(0, 1 - a * 9))
	gui.Size = UDim2.fromOffset(88 * punch, 26 * punch)
	local label = gui.Label
	if label.Text ~= text then
		label.Text = text
	end
	label.TextColor3 = color
	local fade = math.clamp(a * 3 - 2, 0, 1)
	label.TextTransparency = fade
	label.TextStrokeTransparency = 0.1 + fade * 0.9
end

local last
function Numbers.coins(position: Vector3, amount: number)
	local now = os.clock()
	if last and now - last.at < MERGE_TIME and (position - last.position).Magnitude < MERGE_DISTANCE then
		last.total += amount
		return
	end
	local coin = { at = now, position = position, total = amount }
	last = coin
	Effects.emit(0, 0.8, "Coins", GOLD, nil, function(p, a)
		pop(
			p,
			a,
			position + V3(0, 3.5, 0),
			3,
			"+" .. short(coin.total),
			GOLD,
			if coin.total >= 60 then 1.15 else 0.8
		)
	end)
end

-- A short word in the fight, like SUNDERED.
function Numbers.word(position: Vector3, word: string, color: Color3)
	Effects.emit(0, 1.1, "Word", color, nil, function(p, a)
		pop(p, a, position, 3, word, color, 1.25)
		p.BillboardGui.Size += UDim2.fromOffset(110, 0)
	end)
end

local smallAt = 0
function Numbers.damage(position: Vector3, amount: number, color: Color3, big: boolean?)
	if not big and Detail.isLean() then
		if os.clock() - smallAt < LEAN_GAP then
			return
		end
		smallAt = os.clock()
	end
	local side = V3((math.random() - 0.5) * 3, 0, 0)
	Effects.emit(0, if big then 1 else 0.7, "Number", color, nil, function(p, a)
		pop(p, a, position + side, 4, short(amount), color, if big then 1.7 else 1.05)
	end)
end

return Numbers
