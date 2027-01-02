-- Large gothic announcements across the upper part of the screen. Short, one after the other, never clickable.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Monsters = require(game:GetService("ReplicatedStorage").Shared.config.Monsters)
local Relics = require(game:GetService("ReplicatedStorage").Shared.config.Relics)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local BossBar = require(script.Parent.BossBar)
local RunInfo = require(script.Parent.RunInfo)

local Banner = {}

local SHOW = 1.5
local COMPACT_SHOW = 1.7 -- with the fade it stays under two seconds
local MAX_WAITING = 2
local GATES = { "FIRST", "SECOND", "THIRD", "FOURTH" }
local FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.28, 0.12),
	NumberSequenceKeypoint.new(0.72, 0.12),
	NumberSequenceKeypoint.new(1, 1),
})

local parent: Frame
local queue = {}
local busy = false

local function line(holder, y, color)
	return Kit.make("Frame", {
		BackgroundColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromOffset(0, 3),
		Parent = holder,
	}, { Kit.make("UIGradient", { Transparency = FADE }) })
end

-- A wave that starts while you fight: a small plate under the wave counter, away from where the blows land.
local function presentWave(item)
	local wave: RunInfo.Wave = item.wave
	local holder = Kit.make("CanvasGroup", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, math.max(62, BossBar.bottom())),
		Size = UDim2.fromOffset(500, 72),
		Parent = parent,
	})
	local plate = Kit.plate({
		BackgroundTransparency = 0.1,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6),
		Parent = holder,
	})
	local icons = RunInfo.icons(wave.answer)
	for index, name in icons do
		Icons.create(name, 40, {
			Position = UDim2.fromOffset(10 + (index - 1) * 38, 13),
			ZIndex = 2,
			Parent = plate,
		})
	end
	local left = 18 + #icons * 38
	local function row(text: string, y: number, height: number, size: number, color: Color3)
		local label = Kit.label({
			Text = text,
			FontFace = Kit.fontBold,
			TextScaled = true,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(left, y),
			Size = UDim2.new(1, -left - 8, 0, height),
			ZIndex = 2,
			Parent = plate,
		})
		Kit.make("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 15, Parent = label })
	end
	row(`WAVE {item.number}  {string.upper(wave.name)}`, 4, 32, 30, Kit.colors.gold)
	row(wave.tip, 36, 26, 21, Kit.colors.text)
	Kit.popIn(holder)
	task.wait(COMPACT_SHOW)
	TweenService:Create(holder, TweenInfo.new(0.25), { GroupTransparency = 1 }):Play()
	task.wait(0.25)
	holder:Destroy()
end

local function present(item)
	if item.wave then
		presentWave(item)
		return
	end
	local height = if item.sub then 128 else 96
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, math.max(62, BossBar.bottom())),
		Size = UDim2.fromOffset(900, height),
		Parent = parent,
	})
	local band = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Parent = holder,
	}, { Kit.make("UIGradient", { Transparency = FADE }) })
	local lines = { line(holder, 0, item.color), line(holder, 1, item.color) }
	local title = Kit.title({
		Text = item.text,
		FontFace = Kit.fontTitle,
		TextSize = 86,
		TextColor3 = item.color:Lerp(Color3.fromRGB(255, 236, 200), 0.22),
		TextWrapped = false,
		Size = UDim2.new(1, 0, 0, 92),
		Parent = holder,
	})
	Kit.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 170, 150)),
		Parent = title,
	})
	local fading: { any } = { title, title:FindFirstChildOfClass("UIStroke") }
	if item.sub then
		local sub = Kit.title({
			Text = item.sub,
			TextSize = 28,
			Position = UDim2.fromOffset(150, 86),
			Size = UDim2.new(1, -300, 0, 36),
			Parent = holder,
		})
		sub.TextScaled = true -- a long sentence shrinks instead of running off the screen
		Kit.make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 16, Parent = sub })
		table.insert(fading, sub)
		table.insert(fading, sub:FindFirstChildOfClass("UIStroke"))
	end
	local icons = {}
	if item.answer then
		local sign = RunInfo.sign(item.answer, 48, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 40, 0.5, 0),
			Parent = holder,
		})
		table.insert(icons, sign)
	end
	if item.icon then
		task.wait() -- the text has to be laid out before its width is known
		local scale = (parent:FindFirstChildOfClass("UIScale") :: UIScale).Scale
		local half = title.TextBounds.X / 2 / scale + 60
		for _, side in { -1, 1 } do
			table.insert(
				icons,
				Icons.create(item.icon, 64, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, side * half, 0, 48),
					Parent = holder,
				})
			)
		end
	end
	for _, edge in lines do
		TweenService:Create(
			edge,
			TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = UDim2.new(1, 0, 0, 3) }
		):Play()
	end
	local scale = Kit.make("UIScale", { Parent = title })
	if not GuiService.ReducedMotionEnabled then
		scale.Scale = 1.7
		TweenService
			:Create(
				scale,
				TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
				{ Scale = 1 }
			)
			:Play()
	end
	task.wait(item.time or SHOW)
	local out = TweenInfo.new(0.25)
	for _, thing in fading do
		TweenService
			:Create(
				thing,
				out,
				if thing:IsA("UIStroke") then { Transparency = 1 } else { TextTransparency = 1 }
			)
			:Play()
	end
	for _, icon in icons do
		icon:Destroy()
	end
	for _, edge in lines do
		TweenService:Create(edge, out, { Size = UDim2.fromOffset(0, 3) }):Play()
	end
	TweenService:Create(band, out, { BackgroundTransparency = 1 }):Play()
	task.wait(0.25)
	holder:Destroy()
end

-- True while an announcement is on the screen, so hints can keep quiet.
function Banner.showing(): boolean
	return busy
end

-- options: color, sub (second line), icon, time (seconds on screen), urgent (goes before everything that waits)
function Banner.show(text: string, options: { [string]: any }?)
	local item = table.clone(options or {})
	item.text = text
	item.color = item.color or Kit.colors.gold
	if item.urgent then
		table.insert(queue, 1, item)
	else
		table.insert(queue, item)
	end
	-- Old news is worse than no news.
	while #queue > MAX_WAITING do
		table.remove(queue, if queue[1].urgent then 2 else 1)
	end
	if busy then
		return
	end
	busy = true
	while queue[1] do
		local ok, err = pcall(present, table.remove(queue, 1))
		if not ok then
			warn(err)
		end
	end
	busy = false
end

local FIRE = Color3.fromRGB(255, 98, 40)
local BLOOD = Color3.fromRGB(226, 52, 50)
local CRYSTAL = Color3.fromRGB(80, 200, 255)

local on = {}

function on.wave(event, run)
	if event.kind == "normal" then
		local wave = RunInfo.wave(event.character or run.character, run.preview)
		if wave and Store.get("fighting") then
			Banner.show(`Wave {event.wave}`, { wave = wave, number = event.wave })
		else
			Banner.show(
				`Wave {event.wave}`,
				{ sub = wave and `{wave.name}: {wave.tip}`, answer = wave and wave.answer }
			)
		end
		return
	end
	local name
	for _, entry in run.preview or {} do
		local def = Monsters[entry.monster]
		if def and def.boss then
			name = def.name
		end
	end
	Banner.show(
		if event.kind == "final" then "FINAL BOSS" else "BOSS",
		{ color = BLOOD, sub = name, icon = "boss", urgent = true }
	)
end

function on.gate(event)
	local gate = GATES[event.path] or "NEW"
	if (event.opensIn or 0) > 0 then
		Banner.show(
			`A {string.lower(gate)} gate stirs`,
			{ color = FIRE, sub = `It breaks in {event.opensIn} waves` }
		)
	else
		Banner.show(
			`The {string.lower(gate)} gate breaks`,
			{ color = FIRE, sub = "Monsters come from a new side" }
		)
	end
end

function on.ward()
	Banner.show(
		"BREAK THE WARD",
		{ color = Color3.fromRGB(150, 90, 255), sub = "Your hero hits it five times as hard", urgent = true }
	)
end

function on.wardBreak()
	Banner.show("WARD BROKEN", { color = Kit.colors.gold, sub = "Strike now!", urgent = true })
end

function on.lastStand()
	Banner.show("LAST STAND", {
		color = CRYSTAL,
		sub = "The crystal strikes back",
		icon = "crystal",
		urgent = true,
	})
end

function on.relic(event)
	local relic = Relics.defs[event.id]
	if relic then
		Banner.show(relic.name, {
			color = relic.color:Lerp(Color3.fromRGB(255, 236, 200), 0.2),
			sub = relic.text,
			icon = relic.icon,
		})
	end
end

function on.overdrive()
	Banner.show(
		"WAR CRY",
		{ color = FIRE, sub = "Every defender attacks twice as fast", icon = "flame", urgent = true }
	)
end

function on.down(event, _, localId)
	if event.user == localId then
		Banner.show(
			"KNOCKED OUT",
			{ color = Kit.colors.red, sub = "Back on your feet in a moment", urgent = true }
		)
	end
end

function Banner.start(root: Frame)
	parent = root
	local localId = game:GetService("Players").LocalPlayer.UserId
	Store.observe("events", function(events)
		local run = Store.get("run")
		for _, event in run and events or {} do
			if on[event.t] then
				task.spawn(on[event.t], event, run, localId)
			end
		end
	end)
	Store.observe("run", function(run)
		if not run then
			queue = {}
		end
	end)
end

return Banner
