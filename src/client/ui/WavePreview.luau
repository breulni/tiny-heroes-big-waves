-- What the next wave brings, bottom left while the team prepares: portrait, count and what makes it dangerous.
local Monsters = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Monsters)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local ModelView = require(script.Parent.ModelView)

local WavePreview = {}

local WIDTH, ROW, GAP = 300, 58, 5
local MAX = 4
local VIEW = { yaw = 30, pitch = 12, zoom = 1.3, rise = -0.08 }
local holder
local shownKey

local function buildRow(index, entry)
	local def = Monsters[entry.monster]
	local boss = def.boss ~= nil
	local plate = Kit.plate({
		BackgroundColor3 = if boss then Color3.fromRGB(104, 28, 32) else Kit.colors.paperDark,
		BackgroundTransparency = 0.12,
		Size = UDim2.fromOffset(WIDTH, ROW),
		LayoutOrder = index,
		Parent = holder,
	})
	local niche = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(60, ROW - 8),
		ZIndex = 2,
		Parent = plate,
	}, { Kit.corner(4) })
	if not ModelView.monster({ Parent = niche }, entry.monster, VIEW) then
		Icons.create("skull", 38, { Position = UDim2.fromOffset(11, 4), Parent = niche })
	end
	if boss then
		Icons.create("boss", 40, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -30, 0.5, 0),
			ZIndex = 3,
			Parent = plate,
		})
	else
		Kit.label({
			Text = `x{entry.count}`,
			FontFace = Kit.fontBold,
			TextSize = 30,
			TextColor3 = Kit.colors.gold,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 0),
			Size = UDim2.new(0, 54, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
			Parent = plate,
		})
	end
	Kit.label({
		Text = def.name,
		FontFace = Kit.fontBold,
		TextSize = 24,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(74, if def.hint then 2 else 0),
		Size = if def.hint then UDim2.new(1, -132, 0, 29) else UDim2.new(1, -132, 1, 0),
		ZIndex = 2,
		Parent = plate,
	})
	if def.hint then
		Kit.label({
			Text = def.hint,
			TextSize = 21,
			TextColor3 = Color3.fromRGB(255, 150, 96),
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(74, 29),
			Size = UDim2.new(1, -126, 0, 25),
			ZIndex = 2,
			Parent = plate,
		})
	end
end

local function refresh()
	local run, selection = Store.get("run"), Store.get("selection")
	local visible = run ~= nil
		and run.phase == "prep"
		and run.preview ~= nil
		and not run.relicChoice
		and Store.get("possess") == nil
		and not HudKit.walkingOnTouch()
		and not (selection and selection.kind == "tower")
	holder.Visible = visible
	if not visible then
		return
	end
	local key = tostring(run.runId)
	for _, entry in run.preview do
		key ..= `,{entry.monster}{entry.count}`
	end
	if key == shownKey then
		return
	end
	shownKey = key
	Kit.clear(holder)
	Kit.title({
		Text = if run.wave <= 1 then "FIRST WAVE" else "NEXT WAVE",
		TextSize = 25,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(WIDTH, 26),
		LayoutOrder = 0,
		Parent = holder,
	})
	-- Bosses first, they decide what you build.
	local list = {}
	for _, entry in run.preview do
		local def = Monsters[entry.monster]
		if def then
			table.insert(list, if def.boss then 1 else #list + 1, entry)
		end
	end
	for index, entry in list do
		if index <= MAX then
			buildRow(index, entry)
		end
	end
end

function WavePreview.start(root: Frame)
	holder = Kit.make("Frame", {
		Name = "WavePreview",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -184), -- above FIGHT,
		Size = UDim2.fromOffset(WIDTH, (ROW + GAP) * MAX + 26),
		Visible = false,
		Parent = root,
	}, {
		Kit.make("UIListLayout", {
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, GAP),
		}),
	})
	for _, key in { "run", "selection", "possess", "walking" } do
		Store.observe(key, refresh)
	end
end

return WavePreview
