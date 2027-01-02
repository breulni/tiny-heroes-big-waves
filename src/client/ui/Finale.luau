-- The end of the road: after The Abyss Gate falls on Normal, a short scene of your hero and the defenders who held
-- the crystal, then one card that says what Hard changes. A tap skips the scene. To look at it on its own:
-- require(this module).test()
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Classes = require(Shared.config.Classes)
local Heroes = require(Shared.config.Heroes)
local Maps = require(Shared.config.Maps)
local Wardrobe = require(Shared.Wardrobe)
local Store = require(script.Parent.Parent.Store)
local HeroFigure = require(script.Parent.HeroFigure)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local RunInfo = require(script.Parent.RunInfo)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)

local Finale = {}

local LENGTH = 7.5 -- seconds of film before the card comes by itself
local STILL = 4.5 -- the same without motion
local DEFENDERS = 6
local BAR = 74
local PURPLE = Color3.fromRGB(150, 90, 255)
-- x as offset from the middle, y of the feet, in the 1100 x 620 picture. The first two stand closest.
local PLACES = {
	{ -250, 505 },
	{ 250, 505 },
	{ -385, 470 },
	{ 385, 470 },
	{ -500, 425 },
	{ 500, 425 },
}

export type Defender = { heroId: string, level: number?, skin: string? }

function Finale.wants(result: any): boolean
	return type(result) == "table"
		and result.won == true
		and result.mapId == "AbyssGate"
		and result.difficultyId == "Normal"
		and result.mode ~= "endless"
end

-- One of each kind, the strongest form, no more than fit the picture.
local function cast(defenders: { Defender }?): { Defender }
	local best, order = {}, {}
	for _, tower in defenders or {} do
		local id = tower.heroId
		if id and Heroes.get(id) then
			if not best[id] then
				table.insert(order, id)
				best[id] = tower
			elseif (tower.level or 1) > (best[id].level or 1) then
				best[id] = tower
			end
		end
	end
	local list = {}
	for index = 1, math.min(#order, DEFENDERS) do
		list[index] = best[order[index]]
	end
	return list
end

-- A figure that cannot be built leaves its place empty; the scene goes on.
local function ownHero(parent: Instance)
	local profile = Store.get("profile")
	local classId = Players.LocalPlayer:GetAttribute("Hero") or (profile and profile.class) or Classes.FIRST
	if not Classes.get(classId) then
		return
	end
	local model = HeroFigure.build(classId, profile and Wardrobe.outfit(profile, classId))
	if model then
		ModelView.create({ Parent = parent }, model, { yaw = 16, pitch = 4, zoom = 1.05, aspect = 0.75 })
	end
end

local function film(stage: Frame, defenders: { Defender }?, moving: boolean, alive: () -> boolean)
	local function later(seconds: number, action: () -> ())
		task.delay(if moving then seconds else 0, function()
			if alive() then
				local ok, err = pcall(action)
				if not ok then
					warn(err)
				end
			end
		end)
	end
	local function actor(name: string, x: number, foot: number, size: Vector2, order: number): Frame
		local frame = ScreenUtil.box({
			Name = name,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, x, 0, foot),
			Size = UDim2.fromOffset(size.X, size.Y),
			ZIndex = order,
			Parent = stage,
		})
		Scene.image("glow", {
			Position = UDim2.fromScale(0.5, 0.93),
			Size = UDim2.fromScale(1.7, 0.3),
			ImageColor3 = Kit.colors.crystal,
			ImageTransparency = 0.45,
			Parent = frame,
		})
		return frame
	end
	local function enter(frame: Frame)
		local home = frame.Position
		if moving then
			frame.Position = home + UDim2.fromOffset(0, 40)
		end
		Scene.tween(frame, 0.5, { Position = home }, Enum.EasingStyle.Quint)
	end

	local crystal = Icons.create("crystal", 280, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 290),
		ZIndex = 1,
		Parent = stage,
	})
	Kit.popIn(crystal)
	later(0.5, function()
		local frame = actor("Hero", 0, 540, Vector2.new(260, 350), 5)
		ownHero(frame)
		enter(frame)
	end)
	for index, tower in cast(defenders) do
		later(1.1 + index * 0.35, function()
			local place = PLACES[index]
			local size = if index <= 2 then Vector2.new(170, 230) else Vector2.new(140, 190)
			local frame = actor(tower.heroId, place[1], place[2], size, if index <= 2 then 4 else 3)
			ModelView.hero(
				{ Parent = frame },
				tower.heroId,
				math.clamp(tower.level or 1, 1, 4),
				tower.skin,
				{ yaw = if place[1] < 0 then -18 else 18, pitch = 6, aspect = 0.75 }
			)
			enter(frame)
		end)
	end
	later(3.4, function()
		local title = Kit.title({
			Name = "Title",
			Text = "THE GATE IS CLOSED",
			FontFace = Kit.fontTitle,
			TextSize = 94,
			TextColor3 = Color3.fromRGB(255, 232, 180),
			TextWrapped = false,
			Position = UDim2.fromOffset(0, 86),
			Size = UDim2.new(1, 0, 0, 100),
			ZIndex = 8,
			Parent = stage,
		})
		Kit.popIn(title)
	end)
end

-- One row per map that has a rule on Hard.
local function rules(list: ScrollingFrame): number
	local count = 0
	for _, mapId in Maps.ORDER do
		local rule = RunInfo.rule(mapId, "Hard")
		if rule then
			count += 1
			local row = ScreenUtil.card(
				{ Name = mapId, Size = UDim2.new(1, -14, 0, 92), LayoutOrder = count, Parent = list },
				PURPLE
			)
			Icons.create(RunInfo.ruleIcon(rule.id), 48, { Position = UDim2.fromOffset(12, 22), Parent = row })
			ScreenUtil.line({
				Text = Maps.defs[mapId].name,
				TextSize = 27,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(72, 12),
				Size = UDim2.fromOffset(250, 34),
				Parent = row,
			})
			ScreenUtil.line({
				Text = rule.name,
				TextSize = 23,
				TextColor3 = Kit.colors.gold,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(72, 48),
				Size = UDim2.fromOffset(250, 30),
				Parent = row,
			})
			local sentence = Kit.label({
				Text = rule.text or "",
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(334, 8),
				Size = UDim2.new(1, -346, 1, -16),
				Parent = row,
			})
			Kit.make("UITextSizeConstraint", { MaxTextSize = 23, MinTextSize = 15, Parent = sentence })
		end
	end
	return count
end

local function card(root: Frame, choose: (choice: string) -> ())
	local panel = Kit.plate({
		Name = "Card",
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(880, 560),
		Active = true,
		ZIndex = 10,
		Parent = root,
	})
	Kit.title({
		Text = "HARD CHANGES THE RULES",
		FontFace = Kit.fontTitle,
		TextSize = 60,
		TextColor3 = Kit.colors.gold,
		TextWrapped = false,
		Position = UDim2.fromOffset(0, 16),
		Size = UDim2.new(1, 0, 0, 66),
		ZIndex = 2,
		Parent = panel,
	})
	local list = Kit.scroll({
		Position = UDim2.fromOffset(30, 96),
		Size = UDim2.new(1, -52, 0, 326),
		ZIndex = 2,
		Parent = panel,
	})
	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }
	)
	if rules(list) == 0 then
		Kit.label({
			Text = "The same roads, with far tougher monsters.",
			TextSize = 28,
			Size = UDim2.new(1, -14, 0, 120),
			Parent = list,
		})
	end
	ScreenUtil.fireButton({
		Name = "PlayHard",
		Text = "PLAY HARD",
		TextSize = 46,
		Position = UDim2.new(0.5, -328, 1, -116),
		Size = UDim2.fromOffset(400, 96),
		ZIndex = 2,
		Parent = panel,
	}, function()
		choose("hard")
	end)
	Kit.button({
		Name = "Continue",
		Text = "CONTINUE",
		Color = Kit.colors.paperDark,
		TextSize = 32,
		Position = UDim2.new(0.5, 88, 1, -112),
		Size = UDim2.fromOffset(240, 88),
		ZIndex = 2,
		Parent = panel,
	}, function()
		choose("continue")
	end)
	Kit.popIn(panel)
end

-- Plays the scene and calls done("hard" or "continue") once. Returns a function that takes it all away without
-- calling done. If the scene cannot be built, done("continue") follows right away.
function Finale.play(defenders: { Defender }?, done: (choice: string) -> ()): () -> ()
	local root, gui = Kit.screen("Finale", 20)
	local over = false
	local scene = true -- false once the card is up
	Toast.hide(true)
	local function close()
		over = true
		Toast.hide(false)
		gui:Destroy()
	end
	local function choose(choice: string)
		if not over then
			close()
			done(choice)
		end
	end
	local ok, err = pcall(function()
		ScreenUtil.tall(gui, root)
		local moving = not GuiService.ReducedMotionEnabled
		local bleed = Scene.bleed(root)
		Scene.gradient({ Size = UDim2.fromScale(1, 1), Parent = bleed }, {
			Kit.colors.ink,
			Kit.colors.ink:Lerp(PURPLE, 0.35),
			Kit.colors.ink:Lerp(Kit.colors.crystal, 0.2),
		})
		Scene.beams(bleed, UDim2.fromScale(0.5, 0.45), Kit.colors.crystal, 1500)
		Scene.embers(bleed, 16, Kit.colors.gold)
		local stage = ScreenUtil.box({
			Name = "Stage",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(1100, 620),
			ZIndex = 2,
			Parent = root,
		})
		-- Film bars that slide in from beyond the safe edges.
		local bars = {}
		for index, edge in { 0, 1 } do
			local bar = Kit.make("Frame", {
				Name = "FilmBar",
				BackgroundColor3 = Color3.new(0, 0, 0),
				AnchorPoint = Vector2.new(0.5, edge),
				Position = UDim2.new(0.5, 0, edge, if edge == 0 then -150 else 150),
				Size = UDim2.new(1, 500, 0, if moving then 150 else 150 + BAR),
				ZIndex = 6,
				Parent = root,
			})
			Scene.tween(bar, 0.6, { Size = UDim2.new(1, 500, 0, 150 + BAR) })
			bars[index] = bar
		end
		local hint = Kit.label({
			Text = "Tap to skip",
			TextSize = 22,
			TextColor3 = Kit.colors.muted,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -18),
			Size = UDim2.fromOffset(300, 30),
			ZIndex = 7,
			Parent = root,
		})
		local skip = Kit.backdrop({ Name = "Skip", BackgroundTransparency = 1, ZIndex = 12, Parent = root })
		local function toCard()
			if over or not scene then
				return
			end
			scene = false
			skip:Destroy()
			hint:Destroy()
			stage:Destroy()
			for _, bar in bars do
				bar:Destroy()
			end
			local built, problem = pcall(card, root, choose)
			if not built then
				warn(problem)
				choose("continue")
			end
		end
		skip.Activated:Connect(toCard)
		task.delay(if moving then LENGTH else STILL, toCard)
		film(stage, defenders, moving, function()
			return not over and scene
		end)
	end)
	if not ok then
		warn(err)
		task.defer(choose, "continue")
	end
	return function()
		if not over then
			close()
		end
	end
end

-- For looking at it without winning the game first.
function Finale.test()
	local defenders = {}
	for index = 1, DEFENDERS do
		local id = Heroes.ORDER[index]
		if id then
			table.insert(defenders, { heroId = id, level = 3 })
		end
	end
	return Finale.play(defenders, function(choice)
		print("Finale:", choice)
	end)
end

return Finale
