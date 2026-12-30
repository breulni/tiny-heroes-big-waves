-- After some waves the team picks one of three relics: large cards that rise from below. In co-op they show who
-- voted for what. Nothing behind them is blocked, so the team can keep building.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Relics = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Relics)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)

local RelicPicker = {}

local CARD = Vector2.new(252, 300)
local GAP = 22
local VOTER_COLORS = {
	Color3.fromRGB(80, 200, 255),
	Color3.fromRGB(255, 190, 70),
	Color3.fromRGB(110, 210, 90),
	Color3.fromRGB(190, 120, 255),
}

local localId
local ui = {}
local cards = {}
local shownKey

local function buildCard(index, id)
	local relic = Relics.defs[id]
	local x = (index - 2) * (CARD.X + GAP)
	local slot = Kit.make("Frame", {
		Name = id,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, x, 0, 74),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		Parent = ui.group,
	})
	local button = Kit.button({
		Name = "Choose",
		Text = "",
		Color = Kit.colors.paperDark,
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		Parent = slot,
	}, function()
		if HudKit.request("relic", { index = index }) then
			Sound.play("upgrade")
		end
	end)
	-- The niche glows in the relic's own colour.
	local niche = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.white,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 140),
		ClipsDescendants = true,
		Parent = button,
	}, {
		Kit.corner(5),
		Kit.rim(2, relic.color:Lerp(Kit.colors.edge, 0.3)),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(
				Kit.colors.ink:Lerp(relic.color, 0.08),
				Kit.colors.ink:Lerp(relic.color, 0.5)
			),
		}),
	})
	Kit.glow(niche, relic.color, UDim2.fromOffset(260, 260), 0)
	Icons.create(relic.icon, 108, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
		Parent = niche,
	})
	Kit.title({
		Text = relic.name,
		FontFace = Kit.fontTitle,
		TextSize = 36,
		TextWrapped = false,
		TextColor3 = relic.color:Lerp(Color3.fromRGB(255, 236, 200), 0.5),
		Position = UDim2.fromOffset(4, 152),
		Size = UDim2.new(1, -8, 0, 40),
		Parent = button,
	})
	Kit.label({
		Text = relic.text,
		TextSize = 25,
		LineHeight = 0.92,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(16, 194),
		Size = UDim2.new(1, -32, 1, -200),
		Parent = button,
	})
	local voters = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, 0, 0, 34),
		ZIndex = 5,
		Parent = slot,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})
	if not GuiService.ReducedMotionEnabled then
		slot.Position += UDim2.fromOffset(0, 520)
		TweenService:Create(
			slot,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (index - 1) * 0.09),
			{ Position = UDim2.new(0.5, x, 0, 74) }
		):Play()
	end
	cards[index] = {
		rim = button:FindFirstChildOfClass("UIStroke"),
		color = relic.color:Lerp(Kit.colors.edge, 0.35),
		voters = voters,
	}
	cards[index].rim.Color = cards[index].color
	cards[index].rim.Thickness = 3
end

local function showVotes(run, votes)
	for index, card in cards do
		Kit.clear(card.voters)
		local mine = votes[tostring(localId)] == index
		card.rim.Color = if mine then Kit.colors.gold else card.color
		card.rim.Thickness = if mine then 6 else 3
		if #run.players < 2 then
			continue
		end
		for seat, player in run.players do
			if votes[tostring(player.userId)] ~= index then
				continue
			end
			local chip = Kit.make("Frame", {
				BackgroundColor3 = VOTER_COLORS[(seat - 1) % #VOTER_COLORS + 1]:Lerp(Kit.colors.ink, 0.45),
				Size = UDim2.fromOffset(100, 32),
				Parent = card.voters,
			}, { Kit.corner(5), Kit.rim(2) })
			Kit.label({
				Text = if player.userId == localId then "You" else player.name,
				FontFace = Kit.fontBold,
				TextSize = 18,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(6, 0),
				Size = UDim2.new(1, -12, 1, 0),
				ZIndex = 5,
				Parent = chip,
			})
		end
	end
end

local function refresh()
	local run = Store.get("run")
	local choice = run and not Store.get("result") and run.relicChoice or nil
	ui.gui.Enabled = choice ~= nil
	if not choice then
		if shownKey then
			shownKey = nil
			Kit.clear(ui.group)
			cards = {}
		end
		return
	end
	local key = `{run.runId}/{run.wave}/{table.concat(choice.options, ",")}`
	if key ~= shownKey then
		shownKey = key
		Kit.clear(ui.group)
		cards = {}
		for index, id in choice.options do
			if Relics.defs[id] then
				buildCard(index, id)
			end
		end
		Kit.popIn(ui.title)
		Sound.play("evolve")
	end
	showVotes(run, choice.votes or {})
end

function RelicPicker.start()
	localId = Players.LocalPlayer.UserId
	local root
	root, ui.gui = Kit.screen("RelicPicker", 4)
	ui.gui.Enabled = false
	-- A shadow behind the cards that lets every tap through.
	Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 40),
		Size = UDim2.new(1, 200, 0, 440),
		Parent = root,
	}, {
		Kit.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.25),
				NumberSequenceKeypoint.new(0.8, 0.25),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	local area = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 72),
		Size = UDim2.new(1, 0, 0, 400),
		Parent = root,
	})
	ui.title = Kit.title({
		Text = "Choose a relic for this run",
		FontFace = Kit.fontTitle,
		TextSize = 50,
		TextColor3 = Kit.colors.gold,
		Size = UDim2.new(1, 0, 0, 48),
		Parent = area,
	})
	local bar = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 50),
		Size = UDim2.fromOffset(300, 8),
		ClipsDescendants = true,
		Parent = area,
	}, { Kit.corner(4) })
	ui.timer = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.orange,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1),
		Parent = bar,
	}, { Kit.corner(4) })
	ui.group = Kit.make("Frame", {
		Name = "Cards",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = area,
	})
	Store.observe("run", refresh)
	Store.observe("result", refresh)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local run = Store.get("run")
			if run and run.relicChoice then
				local left = HudKit.left(run.relicChoice.endsAt)
				ui.timer.Size = UDim2.fromScale(math.clamp(left / Relics.CHOOSE_TIME, 0, 1), 1)
			end
		end
	end)
end

return RelicPicker
