-- Lives, wave and coins as one forged strip in the free middle of the Roblox top bar, so the map stays clear.
local GuiService = game:GetService("GuiService")
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)

local TopBar = {}

local HEIGHT = 58
local DANGER = 0.3 -- share of the lives from where the number burns red
local SAFE_TEXT = Color3.fromRGB(190, 236, 255)

local ui = {}
local shown = { runId = nil :: number?, coins = 0, lives = 0, wave = 0 }
local prepTotal, prepEnds = 1, 0

-- Frame that hangs `y` design pixels below the top edge of the screen, whatever the Roblox top bar takes.
function TopBar.lifted(root: Frame, name: string, y: number, height: number): Frame
	local frame = Kit.make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height),
		Parent = root,
	})
	local scale = root:FindFirstChildOfClass("UIScale") :: UIScale
	local function lift()
		frame.Position = UDim2.fromOffset(0, y - math.max(GuiService.TopbarInset.Height - 3, 0) / scale.Scale)
	end
	lift()
	scale:GetPropertyChangedSignal("Scale"):Connect(lift)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(lift)
	return frame
end

local function value(parent, x, width, anchor, icon, iconSize, color)
	local plate = Kit.plate({
		AnchorPoint = Vector2.new(anchor, 0),
		Position = UDim2.new(0.5, x, 0, 4),
		Size = UDim2.fromOffset(width, HEIGHT - 10),
		Parent = parent,
	})
	Icons.create(icon, iconSize, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 28, 0.5, 0),
		ZIndex = 2,
		Parent = plate,
	})
	return plate,
		Kit.label({
			Text = "0",
			FontFace = Kit.fontBold,
			TextSize = 32,
			TextColor3 = color,
			Position = UDim2.fromOffset(52, 0),
			Size = UDim2.new(1, -60, 1, -2),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 2,
			Parent = plate,
		})
end

local function build(root)
	local strip = TopBar.lifted(root, "TopBar", 0, HEIGHT)
	ui.lives, ui.livesText = value(strip, -88, 138, 1, "crystal", 40, SAFE_TEXT)
	ui.coins, ui.coinsText = value(strip, 88, 158, 0, "coin", 36, Color3.fromRGB(255, 220, 140))

	-- The wave sits on top, larger, between the two.
	local plate = Kit.plate({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(186, HEIGHT),
		ZIndex = 3,
		Parent = strip,
	})
	ui.wave = Kit.label({
		Text = "",
		FontFace = Kit.fontTitle,
		TextSize = 40,
		TextColor3 = Kit.colors.gold,
		RichText = true,
		Position = UDim2.fromOffset(0, -3),
		Size = UDim2.new(1, 0, 1, -4),
		ZIndex = 4,
		Parent = plate,
	})
	-- Burns down while the team prepares.
	ui.fuse = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.orange,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, -16, 0, 5),
		ZIndex = 4,
		Visible = false,
		Parent = plate,
	}, { Kit.corner(3) })
end

local function refresh(run)
	if not run then
		shown.runId = nil
		return
	end
	local same = run.runId == shown.runId
	local wave, coins = math.max(run.wave, 1), math.floor(run.coins)
	ui.wave.Text = if run.totalWaves
		then `Wave {wave}<font color="#a8a6b0" size="28"> / {run.totalWaves}</font>`
		else `Wave {wave}`
	ui.livesText.Text = tostring(run.lives)
	ui.coinsText.Text = tostring(coins)
	local danger = run.lives / math.max(run.maxLives, 1) <= DANGER
	ui.livesText.TextColor3 = if danger then Color3.fromRGB(255, 92, 78) else SAFE_TEXT
	if same then
		if coins ~= shown.coins then
			Kit.bump(ui.coins, 1.08)
		end
		if run.lives < shown.lives then
			Kit.bump(ui.lives, 1.3)
		end
		if wave ~= shown.wave then
			Kit.bump(ui.wave, 1.4)
		end
	end
	if run.phase == "prep" and run.prepLeft then
		-- The first moment of a preparation is its full length.
		if not same or wave ~= shown.wave or run.prepLeft > prepTotal or not ui.fuse.Visible then
			prepTotal = math.max(run.prepLeft, 0.1)
		end
	end
	ui.fuse.Visible = run.phase == "prep" and run.prepLeft ~= nil
	prepEnds = run.prepEnds or 0
	shown.runId, shown.coins, shown.lives, shown.wave = run.runId, coins, run.lives, wave
end

-- Real seconds until the next wave starts by itself, nil outside a preparation. Stands still during a relic choice.
function TopBar.prepLeft(): number?
	local run = Store.get("run")
	if not run or run.phase ~= "prep" or not run.prepLeft then
		return nil
	end
	if run.relicChoice then
		return run.prepLeft / (run.speed or 1)
	end
	return math.max(0, prepEnds - os.clock())
end

function TopBar.start(root: Frame)
	build(root)
	Store.observe("run", refresh)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local left = TopBar.prepLeft()
			if left then
				local share = math.clamp(left * (Store.get("run").speed or 1) / prepTotal, 0, 1)
				ui.fuse.Size = UDim2.new(share, -16 * share, 0, 5)
			end
		end
	end)
end

return TopBar
