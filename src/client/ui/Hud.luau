-- The screen during a run. Every part lives in its own file and draws into one shared root.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local HudKit = require(script.Parent.HudKit)
local HeroBar = require(script.Parent.HeroBar)
local Fight = require(script.Parent.Parent.world.Fight)
local Specials = require(script.Parent.Specials)
local WarCry = require(script.Parent.WarCry)
local WaveControls = require(script.Parent.WaveControls)
local Vignette = require(script.Parent.Vignette)

local Hud = {}

local PARTS = {
	"TopBar",
	"BossBar",
	"HeroBar",
	"Specials",
	"WavePreview",
	"WaveControls",
	"WarCry",
	"BattleButtons",
	"ComboMeter",
	"FightButton",
	"RootAlert",
	"RelicTray",
	"CornerMenu",
	"Banner",
	"RuleBadge",
}
local HERO_KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
}

-- The keys to attack belong to world/Fight, which has priority over these. Picking a defender goes back to the map.
local function buildKeys(): InputContext
	local context = Kit.make("InputContext", { Name = "HudKeys", Enabled = false })
	local function bind(name, keyCode, onPress)
		local action = Kit.make("InputAction", { Name = name, Parent = context })
		Kit.make("InputBinding", { KeyCode = keyCode, Parent = action })
		action.Pressed:Connect(onPress)
	end
	for index, keyCode in HERO_KEYS do
		bind(`Hero{index}`, keyCode, function()
			Fight.stop()
			HeroBar.toggle(index)
		end)
	end
	bind("Special", Enum.KeyCode.Q, Specials.fireFirst)
	bind("WarCry", Enum.KeyCode.E, WarCry.fire)
	bind("Fight", Enum.KeyCode.R, Fight.toggle)
	bind("StartWave", Enum.KeyCode.F, WaveControls.startWave)
	context.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return context
end

function Hud.start()
	local root, gui = Kit.screen("Hud", 1)
	gui.Enabled = false
	Vignette.start()
	for _, name in PARTS do
		-- One broken part should not take the whole battle screen down.
		local ok, err = pcall(function()
			require(script.Parent[name]).start(root)
		end)
		if not ok then
			warn("Hud part", name, "failed to start:", err)
		end
	end
	require(script.Parent.RelicPicker).start()

	local keys = buildKeys()
	local function updateKeys()
		keys.Enabled = HudKit.keyboard() and gui.Enabled
	end
	-- The result screen has the whole screen for itself.
	local function updateVisible()
		gui.Enabled = Store.get("run") ~= nil and Store.get("result") == nil
		updateKeys()
		if not gui.Enabled then
			Vignette.stop()
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateKeys)
	Store.observe("result", updateVisible)

	local lives, runId
	Store.observe("run", function(run)
		updateVisible()
		if not run then
			runId = nil
			if Store.get("selection") then
				Store.set("selection", nil)
			end
			return
		end
		if gui.Enabled and run.runId == runId and run.lives < lives then
			Vignette.flash(Color3.fromRGB(200, 24, 28))
		end
		lives, runId = run.lives, run.runId
	end)
end

return Hud
