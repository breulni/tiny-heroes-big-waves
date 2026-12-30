-- The summon itself: the circle spins up, the colour of the rarity breaks out, a silhouette rises and catches
-- light. Works on top of the lobby and on top of the result screen. The server already picked the hero.
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Heroes = require(Shared.config.Heroes)
local Rarities = require(Shared.config.Rarities)
local Store = require(script.Parent.Parent.Store)
local Sound = require(script.Parent.Parent.world.Sound)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local RuneCircle = require(script.Parent.RuneCircle)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)

local Ritual = {}

local SPIN = 1.5
local SILHOUETTE = 0.75
local BLACK = Color3.new(0, 0, 0)

local root, gui, stage, bleed
local serial = 0 -- raising it cancels the running animation
local skip = false

local function build()
	root, gui = Kit.screen("Ritual", 20)
	gui.Enabled = false
	ScreenUtil.tall(gui, root)
	bleed = Scene.bleed(root, Color3.fromRGB(7, 7, 13))
	bleed.Activated:Connect(function()
		skip = true
	end)
	stage = ScreenUtil.box({ Name = "Stage", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = root })
end

local function close()
	serial += 1
	gui.Enabled = false
	Kit.clear(stage)
	Kit.clear(bleed)
end

-- Waits unless the player taps. False when the ritual was closed meanwhile.
local function hold(token: number, time: number): boolean
	local started = os.clock()
	while os.clock() - started < time and not skip and token == serial do
		task.wait()
	end
	return token == serial
end

-- What this summon means for the player, in one line.
local function outcome(result, def, rarity): string
	if result.joined then
		return "Joins your team right away"
	end
	if result.isNew then
		return def.blurb
	end
	if (result.refund or 0) > 0 then
		return `Champion copies complete: {result.refund} stars back`
	end
	local owned = ((Store.get("profile") or {}).heroes or {})[result.heroId]
	local left = rarity.copies - (owned and owned.copies or 1)
	if left <= 0 then
		return "+1 copy. The Champion form is ready to unlock!"
	end
	return `+1 copy. {left} more to unlock the Champion form`
end

local function teamButton(heroId: string, onDone: () -> ())
	local profile = Store.get("profile") or {}
	local team = table.clone(profile.team or {})
	local full = #team >= (profile.teamSlots or Balance.TEAM_SIZE)
	if full and Store.get("run") then
		return nil
	end
	return {
		text = if full then "CHANGE TEAM" else "ADD TO TEAM",
		color = Kit.colors.orange,
		act = function()
			if full then
				onDone()
				ScreenUtil.go("Team")
				return
			end
			table.insert(team, heroId)
			if
				ScreenUtil.request("setTeam", { team = team }, `{Heroes.defs[heroId].name} joins your team`)
			then
				onDone()
			end
		end,
	}
end

local function showButtons(options)
	local count = #options
	local width, gap = 340, 20
	for i, option in options do
		local x = (i - (count + 1) / 2) * (width + gap)
		local button = Kit.button({
			Name = option.name or option.text,
			Text = option.text,
			Color = option.color or Kit.colors.paperDark,
			TextSize = if option.color then 34 else 28,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, x, 1, -14),
			Size = UDim2.fromOffset(width, 90),
			ZIndex = 6,
			Parent = stage,
		}, option.act)
		Kit.popIn(button)
	end
end

-- actions: { onClose = function, again = { text, act }? }
function Ritual.play(result, actions)
	local def = Heroes.defs[result.heroId]
	local rarity = def and Rarities.defs[result.rarity or def.rarity]
	if not rarity then
		return
	end
	if not gui then
		build()
	end
	close()
	serial += 1
	local token = serial
	skip = false
	gui.Enabled = true
	local color = rarity.color

	local function done()
		if token == serial then
			close()
			if actions.onClose then
				actions.onClose()
			end
		end
	end

	-- Built before the circle spins, so its texture has time to arrive.
	local owned = ((Store.get("profile") or {}).heroes or {})[result.heroId]
	local hero, turn = ModelView.hero({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 34),
		Size = UDim2.fromOffset(600, 400),
		ImageColor3 = BLACK,
		Visible = false,
		ZIndex = 3,
		Parent = stage,
	}, result.heroId, 1, owned and owned.skin, { aspect = 1.5, pitch = 5, yaw = 22 })

	-- The circle, still in the blue of the crystal.
	local aura = Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(700, 560),
		ImageColor3 = Kit.colors.crystal,
		ImageTransparency = 0.7,
		Parent = bleed,
	})
	Scene.embers(bleed, 12, color)
	Scene.vignette(bleed, 0.8)
	local circle = RuneCircle.create({
		Position = UDim2.new(0.5, 0, 0, 250),
		ZIndex = 1,
		Parent = stage,
	}, 460, Kit.colors.crystal)
	Sound.play("special")
	if not GuiService.ReducedMotionEnabled then
		circle.spinUp(SPIN)
		Scene.tween(aura, SPIN, { Size = UDim2.fromOffset(1100, 900), ImageTransparency = 0.35 })
		if not hold(token, SPIN * 0.6) then
			return
		end
		-- The first hint of what is coming.
		circle.color(color, 0.35)
		Scene.tween(aura, 0.35, { ImageColor3 = color })
		if not hold(token, SPIN * 0.4) then
			return
		end
	end
	skip = false
	circle.color(color, 0.05)
	circle.idle()
	aura.ImageColor3 = color
	Sound.play("summon")

	-- Breakout: light, shock ring and beams.
	Scene.beams(stage, UDim2.new(0.5, 0, 0, 240), color, 2000)
	local shock = Scene.image("ring", {
		Position = UDim2.new(0.5, 0, 0, 250),
		Size = UDim2.fromOffset(200, 200),
		ImageColor3 = color,
		ZIndex = 5,
		Parent = stage,
	})
	Scene.tween(shock, 0.9, { Size = UDim2.fromOffset(2600, 2600), ImageTransparency = 1 })
	local flash = Kit.make("Frame", {
		Name = "Flash",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 500, 1, 300),
		BackgroundColor3 = color,
		ZIndex = 7,
		Parent = stage,
	})
	Scene.tween(flash, 0.45, { BackgroundTransparency = 1 })
	Scene.image("glow", {
		Position = UDim2.new(0.5, 0, 0, 240),
		Size = UDim2.fromOffset(760, 760),
		ImageColor3 = color:Lerp(Kit.colors.white, 0.25),
		ImageTransparency = 0.12,
		ZIndex = 2,
		Parent = stage,
	})

	if hero then
		hero.Visible = true
		Scene.tween(hero, 0.6, { Position = UDim2.fromScale(0.5, 0) }, Enum.EasingStyle.Quint)
	end
	if not hold(token, SILHOUETTE) then
		return
	end

	-- Light on the hero, then the name.
	if hero and turn then
		Scene.tween(hero, 0.35, { ImageColor3 = hero:GetAttribute("Tint") or Kit.colors.white })
		ModelView.sway(hero, turn, 22, 26)
	end
	flash.BackgroundColor3 = Kit.colors.white
	flash.BackgroundTransparency = 0.45
	Scene.tween(flash, 0.5, { BackgroundTransparency = 1 })
	Sound.play(if result.isNew then "evolve" else "reward")

	Scene.gradient({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 150),
		Size = UDim2.new(1, 500, 0, 430),
		ZIndex = 4,
		Parent = stage,
	}, { Color3.fromRGB(7, 7, 13) }, { 1, 0.1, 0 })
	local tag = rarity.name:upper()
	if result.isNew then
		tag = `NEW {tag} HERO`
	end
	if result.pity then
		tag ..= " (GUARANTEED)"
	end
	local function line(y: number, height: number, props: Kit.Props): TextLabel
		props.Position = UDim2.new(0, 0, 1, y)
		props.Size = UDim2.new(1, 0, 0, height)
		props.ZIndex = 5
		props.Parent = stage
		return Kit.title(props)
	end
	line(-262, 34, { Text = tag, TextColor3 = color:Lerp(Kit.colors.white, 0.25), TextSize = 32 })
	local name = line(-236, 88, { Text = def.name, FontFace = Kit.fontTitle, TextSize = 96 })
	Kit.bump(name, 1.5)
	line(-148, 34, {
		Text = outcome(result, def, rarity),
		FontFace = Kit.font,
		TextSize = 28,
		TextColor3 = Kit.colors.text,
	})
	if not hold(token, 0.35) then
		return
	end

	local options = {}
	if result.isNew and not result.joined then
		table.insert(options, teamButton(result.heroId, done))
	elseif not result.isNew and actions.again and actions.again.can() then
		table.insert(options, {
			name = "Again",
			text = actions.again.text,
			color = Kit.colors.purple,
			act = function()
				actions.again.act()
			end,
		})
	end
	table.insert(options, {
		name = "Continue",
		text = "CONTINUE",
		color = if result.joined then Kit.colors.orange else nil,
		act = done,
	})
	showButtons(options)
end

return Ritual
