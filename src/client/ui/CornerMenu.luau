-- Everything you rarely need, behind one button in the top right corner: sound, walking around, leaving the run.
local GuiService = game:GetService("GuiService")
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local TopBar = require(script.Parent.TopBar)
local SoundToggle = require(script.Parent.SoundToggle)
local ViewToggle = require(script.Parent.ViewToggle)

local CornerMenu = {}

local ROW, GAP = HudKit.TOUCH, 8
local ui = {}

local function close()
	ui.shield.Visible = false
end

local function buildConfirm(root)
	ui.confirm = Kit.backdrop({ Name = "Confirm", Visible = false, ZIndex = 20, Parent = root })
	local box = Kit.plate({
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(460, 230),
		Active = true,
		Parent = ui.confirm,
	})
	Kit.title({
		Text = "Abandon the fight?",
		FontFace = Kit.fontTitle,
		TextSize = 46,
		TextColor3 = Kit.colors.gold,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 60),
		ZIndex = 2,
		Parent = box,
	})
	local function choice(text, x, color, onClick)
		Kit.button({
			Text = text,
			Color = color,
			TextSize = 28,
			Position = UDim2.fromOffset(x, 120),
			Size = UDim2.fromOffset(200, 86),
			ZIndex = 2,
			Parent = box,
		}, onClick)
	end
	choice("STAY", 22, Kit.colors.blue, function()
		ui.confirm.Visible = false
	end)
	choice("LEAVE", 238, Kit.colors.red, function()
		ui.confirm.Visible = false
		HudKit.request("leaveRun")
	end)
end

function CornerMenu.start(root: Frame)
	local button = Kit.button({
		Name = "Menu",
		Text = "",
		Color = Kit.colors.paperDark,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		Size = UDim2.fromOffset(HudKit.TOUCH, HudKit.TOUCH),
		Parent = TopBar.lifted(root, "Corner", 4, HudKit.TOUCH),
	}, function()
		ui.shield.Visible = true
		Kit.popIn(ui.menu)
	end)
	Icons.create("menu", 48, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Parent = button,
	})

	-- A tap anywhere else closes the menu.
	ui.shield = Kit.backdrop({
		Name = "MenuShield",
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 15,
		Parent = root,
	})
	ui.shield.Position, ui.shield.AnchorPoint, ui.shield.Size =
		UDim2.new(), Vector2.zero, UDim2.fromScale(1, 1)
	ui.shield.Activated:Connect(close)
	ui.menu = Kit.plate({
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(236, 3 * ROW + 4 * GAP),
		Active = true,
		Parent = ui.shield,
	})
	local function place(index)
		return {
			Position = UDim2.fromOffset(GAP, GAP + (index - 1) * (ROW + GAP)),
			Size = UDim2.new(1, -2 * GAP, 0, ROW),
			ZIndex = 2,
			Parent = ui.menu,
		}
	end
	SoundToggle.row(place(1))
	ui.view = ViewToggle.row(place(2), close)
	local props = place(3)
	props.Name = "Leave"
	props.Text = "Leave run"
	props.Color = Kit.colors.red
	Icons.onButton(
		Kit.button(props, function()
			close()
			Store.set("selection", nil)
			ui.confirm.Visible = true
		end),
		"leave",
		40
	)
	buildConfirm(root)

	-- The names of a team, small, under the button.
	ui.players = Kit.title({
		Text = "",
		TextSize = 22,
		RichText = true,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 44),
		Size = UDim2.fromOffset(180, 100),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = root,
	})
	GuiService.MenuOpened:Connect(close)
	Store.observe("run", function(run)
		if not run or run.phase == "won" or run.phase == "lost" then
			close()
			ui.confirm.Visible = false
		end
		local names = {}
		if run and #run.players > 1 then
			for _, player in run.players do
				local leader = player.userId == run.leader
				table.insert(
					names,
					if leader then `<font color="#ffbe46">{player.name}</font>` else player.name
				)
			end
		end
		ui.players.Text = table.concat(names, "\n")
	end)
	Store.observe("possess", function(possessed)
		ui.players.Visible = possessed == nil
		Kit.setButton(ui.view, nil, nil, possessed == nil)
	end)
end

return CornerMenu
