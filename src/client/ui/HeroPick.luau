-- CHOOSE YOUR HERO: the last screen before a mission. HeroPick.open(go) shows it and calls go() once the player
-- picked a class. The pictures are the player's own avatar in the armor of each class.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Build = require(Shared.Build)
local Classes = require(Shared.config.Classes)
local Wardrobe = require(Shared.Wardrobe)
local Store = require(script.Parent.Parent.Store)
local HeroFigure = require(script.Parent.HeroFigure)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local ModelView = require(script.Parent.ModelView)
local NewLooks = require(script.Parent.NewLooks)
local HeroScreen = require(script.Parent.HeroScreen)
local Scene = require(script.Parent.Scene)
local ScreenUtil = require(script.Parent.ScreenUtil)
local Toast = require(script.Parent.Toast)
local WardrobeScreen = require(script.Parent.WardrobeScreen)

local HeroPick = {}

local GAP = 14
local MARCH_HEIGHT = 104

local view, cards, bottom
local picked: string = Classes.FIRST
local go: (() -> ())? = nil

local function profileRuns(): number
	local profile = Store.get("profile")
	return profile and profile.stats and profile.stats.runs or 0
end

local function picture(card: Frame, classId: string, open: boolean)
	local def = Classes.defs[classId]
	local stage = ScreenUtil.box({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -196),
		ClipsDescendants = true,
		Parent = card,
	})
	Scene.image("glow", {
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(1.8, 1.5),
		ImageColor3 = def.color,
		ImageTransparency = if open then 0.3 else 0.75,
		Parent = stage,
	})
	if not open then
		Icons.create("lock", 84, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Parent = stage,
		}, Kit.colors.muted)
		return
	end
	local profile = Store.get("profile")
	local model = HeroFigure.build(classId, profile and Wardrobe.outfit(profile, classId))
	if model then
		local shown, turn = ModelView.create({ ZIndex = 2, Parent = stage }, model, {
			yaw = 18,
			pitch = 5,
			zoom = 1.08,
			aspect = 0.95,
		})
		ModelView.sway(shown, turn, 14, 20)
	end
end

local function card(index: number, classId: string)
	local def = Classes.defs[classId]
	local open = Classes.get(classId) ~= nil
	local chosen = picked == classId
	local count = #Classes.ORDER
	local frame = ScreenUtil.card({
		Name = classId,
		Position = UDim2.new((index - 1) / count, (index - 1) * GAP / count, 0, 0),
		Size = UDim2.new(1 / count, -GAP * (count - 1) / count, 1, 0),
		Parent = cards,
	}, if open then def.color else nil, chosen)
	picture(frame, classId, open)
	ScreenUtil.line({
		Text = def.name,
		FontFace = Kit.fontTitle,
		TextSize = 46,
		TextColor3 = if open then Kit.colors.white else Kit.colors.muted,
		Position = UDim2.new(0, 8, 1, -194),
		Size = UDim2.new(1, -16, 0, 50),
		ZIndex = 3,
		Parent = frame,
	})
	ScreenUtil.line({
		Text = if not open
			then "Coming soon"
			elseif profileRuns() > 0 then `{def.role}, level {Build.level(
				Build.xp(Store.get("profile"), classId)
			)}`
			else def.role,
		TextSize = 23,
		TextColor3 = if open then def.color else Kit.colors.muted,
		Position = UDim2.new(0, 8, 1, -144),
		Size = UDim2.new(1, -16, 0, 26),
		ZIndex = 3,
		Parent = frame,
	})
	Kit.label({
		Text = if def.traits then table.concat(def.traits, "\n") else def.blurb,
		TextSize = 21,
		TextColor3 = if open then Kit.colors.text else Kit.colors.muted,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.new(0, 12, 1, -110),
		Size = UDim2.new(1, -24, 0, 100),
		ZIndex = 3,
		Parent = frame,
	})
	ScreenUtil.tap(frame, function()
		if not open then
			Toast.show(`The {def.name} is coming soon.`, Kit.colors.blue)
			return
		end
		picked = classId
		view.render()
	end)
end

-- Tells the server which hero it is.
local function choose(): boolean
	local profile = Store.get("profile")
	if profile and profile.class == picked then
		return true
	end
	return (ScreenUtil.request("setClass", { classId = picked }))
end

local function march()
	if not choose() then
		return
	end
	local action = go
	if action then
		action()
	end
end

local function render()
	Kit.clear(cards)
	for index, classId in Classes.ORDER do
		card(index, classId)
	end
	Kit.clear(bottom)
	local skill = Classes.defs[picked].skill
	ScreenUtil.line({
		Text = `{skill.name}: {skill.text}`,
		TextSize = 25,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.new(1, if profileRuns() > 0 then -740 else -400, 1, 0),
		Parent = bottom,
	})
	local looks = Kit.button({
		Name = "Looks",
		Text = "LOOKS",
		Color = Kit.colors.purple,
		TextSize = 34,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -350, 0, 0),
		Size = UDim2.new(0, 170, 1, 0),
		Parent = bottom,
	}, function()
		if choose() then
			WardrobeScreen.open("HeroPick")
		end
	end)
	looks.Visible = profileRuns() > 0 -- the first battle comes before any other menu
	ScreenUtil.dot(looks).Visible = NewLooks.any(true)
	local talents = Kit.button({
		Name = "Talents",
		Text = "TALENTS",
		Color = Kit.colors.blue,
		TextSize = 32,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -534, 0, 0),
		Size = UDim2.new(0, 190, 1, 0),
		Parent = bottom,
	}, function()
		if choose() then
			HeroScreen.open("HeroPick")
		end
	end)
	talents.Visible = looks.Visible
	local profile = Store.get("profile")
	ScreenUtil.dot(talents).Visible = profile ~= nil and HeroScreen.waiting(profile, picked)
	ScreenUtil.fireButton({
		Name = "Go",
		Text = "MARCH",
		TextSize = 56,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 336, 1, 0),
		Parent = bottom,
	}, march)
end

-- go = what happens after the choice; it has to close the screens itself.
function HeroPick.open(action: () -> ())
	go = action
	ScreenUtil.go("HeroPick")
end

function HeroPick.start()
	view = ScreenUtil.stage("HeroPick", "Choose your hero", Kit.colors.orange)
	view.purse.Visible = false
	cards = ScreenUtil.box({
		Name = "Cards",
		Size = UDim2.new(1, 0, 1, -MARCH_HEIGHT - GAP),
		Parent = view.content,
	})
	bottom = ScreenUtil.box({
		Name = "Bottom",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, MARCH_HEIGHT),
		Parent = view.content,
	})
	view.start(render, function()
		local profile = Store.get("profile")
		picked = if profile and Classes.get(profile.class) then profile.class else Classes.FIRST
	end, function()
		Kit.clear(cards)
	end)
end

return HeroPick
