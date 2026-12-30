-- The relics of this run as small icons at the top left. A tap anywhere on them tells what each one does.
local Relics = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").config.Relics)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)

local RelicTray = {}

local ICON, GAP, ROW = 50, 6, 70
local tray, list
local shownKey

local function rebuild(relics)
	Kit.clear(tray)
	Kit.clear(list)
	tray.Size = UDim2.fromOffset(#relics * (ICON + GAP) + 8, HudKit.TOUCH)
	list.Size = UDim2.fromOffset(430, #relics * ROW + 12)
	for index, id in relics do
		local relic = Relics.defs[id]
		if not relic then
			continue
		end
		local niche = Kit.plate({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, (index - 1) * (ICON + GAP), 0.5, 0),
			Size = UDim2.fromOffset(ICON, ICON),
			Parent = tray,
		})
		Icons.create(relic.icon, 36, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 2,
			Parent = niche,
		}, relic.color)
		local y = 6 + (index - 1) * ROW
		Icons.create(
			relic.icon,
			44,
			{ Position = UDim2.fromOffset(14, y + 12), ZIndex = 2, Parent = list },
			relic.color
		)
		Kit.label({
			Text = relic.name,
			FontFace = Kit.fontBold,
			TextSize = 22,
			TextColor3 = relic.color:Lerp(Kit.colors.white, 0.4),
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(72, y + 4),
			Size = UDim2.new(1, -84, 0, 26),
			ZIndex = 2,
			Parent = list,
		})
		Kit.label({
			Text = relic.text,
			TextSize = 17,
			LineHeight = 0.9,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(72, y + 30),
			Size = UDim2.new(1, -84, 0, 38),
			ZIndex = 2,
			Parent = list,
		})
	end
end

local function refresh(run)
	local relics = run and run.relics or {}
	local key = `{run and run.runId}:{table.concat(relics, ",")}`
	if key ~= shownKey then
		shownKey = key
		list.Visible = false
		rebuild(relics)
		if #relics > 0 then
			Kit.popIn(tray)
		end
	end
	tray.Visible = #relics > 0
end

function RelicTray.start(root: Frame)
	tray = Kit.make("TextButton", {
		Name = "Relics",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, -12),
		Visible = false,
		Parent = root,
	})
	list = Kit.plate({
		Name = "RelicList",
		BackgroundTransparency = 0,
		Position = UDim2.fromOffset(14, 74),
		Visible = false,
		ZIndex = 10,
		Parent = root,
	})
	tray.Activated:Connect(function()
		list.Visible = not list.Visible
		if list.Visible then
			Store.set("selection", nil) -- the tower panel opens in the same place
			Kit.popIn(list)
		end
	end)
	Store.observe("run", refresh)
	Store.observe("selection", function(selection)
		if selection then
			list.Visible = false
		end
	end)
end

return RelicTray
