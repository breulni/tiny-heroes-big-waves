-- Name and health of the boss on the field, under the wave plate. Reads the same snapshots as the 3D view.
local TweenService = game:GetService("TweenService")
local Monsters = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Monsters)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local TopBar = require(script.Parent.TopBar)

local BossBar = {}

local WIDTH = 470
local ENRAGED = 16 -- flag in server/run/Snapshot
local ui = {}
local bosses = {} -- [monsterId] = { def, hp }
local shownId, shownHp

-- The final boss goes before a mini boss.
local function current()
	local best
	for id, boss in bosses do
		if not best or (boss.def.boss == "final" and bosses[best].def.boss ~= "final") then
			best = id
		end
	end
	return best
end

local function show()
	local id = current()
	ui.holder.Visible = id ~= nil
	if not id then
		shownId = nil
		return
	end
	local boss = bosses[id]
	if id ~= shownId then
		shownId, shownHp = id, nil
		ui.name.Text = boss.def.name
		ui.lag.Size = UDim2.fromScale(1, 1)
		Kit.popIn(ui.holder)
	end
	if boss.hp ~= shownHp then
		shownHp = boss.hp
		ui.fill.Size = UDim2.fromScale(boss.hp, 1)
		-- The lost part stays white for a moment, so a big blow is visible.
		TweenService:Create(
			ui.lag,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = UDim2.fromScale(boss.hp, 1) }
		):Play()
	end
	ui.fill.BackgroundColor3 = if boss.enraged then Kit.colors.orange else Color3.fromRGB(206, 40, 46)
end

local function onSnapshot(data)
	local run = Store.get("run")
	if not run or next(bosses) == nil or typeof(data) ~= "buffer" then
		return
	end
	if buffer.readu16(data, 0) ~= run.runId % 65536 then
		return
	end
	for i = 0, buffer.readu8(data, 2) - 1 do
		local offset = 3 + i * 6
		local boss = bosses[buffer.readu16(data, offset)]
		if boss then
			boss.hp = buffer.readu8(data, offset + 4) / 255
			boss.enraged = bit32.btest(buffer.readu8(data, offset + 5), ENRAGED)
		end
	end
	show()
end

local function onEvents(events)
	for _, event in events or {} do
		if event.t == "spawn" then
			local def = Monsters[event.kind]
			if def and def.boss then
				bosses[event.id] = { def = def, hp = 1 }
			end
		elseif event.t == "death" or event.t == "leak" then
			bosses[event.id] = nil
		elseif event.t == "wave" or event.t == "over" then
			bosses = {}
		end
	end
	show()
end

-- Where the bar ends on the screen, 0 without a boss. Announcements stay below it.
function BossBar.bottom(): number
	if not ui.holder or not ui.holder.Visible then
		return 0
	end
	return ui.strip.Position.Y.Offset + ui.strip.Size.Y.Offset + 8
end

function BossBar.start(root: Frame)
	local strip = TopBar.lifted(root, "Boss", 64, 60)
	ui.strip = strip
	ui.holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(WIDTH, 60),
		Visible = false,
		Parent = strip,
	})
	ui.name = Kit.title({
		Text = "",
		FontFace = Kit.fontTitle,
		TextSize = 30,
		TextColor3 = Color3.fromRGB(255, 214, 196),
		TextWrapped = false,
		Size = UDim2.new(1, 0, 0, 30),
		ZIndex = 3,
		Parent = ui.holder,
	})
	local frame = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		Position = UDim2.fromOffset(20, 32),
		Size = UDim2.new(1, -20, 0, 22),
		ClipsDescendants = true,
		Parent = ui.holder,
	}, { Kit.corner(4), Kit.rim(2) })
	ui.lag = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 226, 190),
		Size = UDim2.fromScale(1, 1),
		Parent = frame,
	}, { Kit.corner(4) })
	ui.fill = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = frame }, {
		Kit.corner(4),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(190, 190, 190)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 110, 110)),
			}),
		}),
	})
	Icons.create("boss", 58, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(14, 38),
		ZIndex = 4,
		Parent = ui.holder,
	})
	Api.snapshot.OnClientEvent:Connect(onSnapshot)
	Store.observe("events", onEvents)
	local runId
	Store.observe("run", function(run)
		if not run or run.runId ~= runId then
			runId = run and run.runId
			bosses = {}
			show()
		end
	end)
end

return BossBar
