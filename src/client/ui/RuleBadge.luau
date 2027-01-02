-- The rule of this map on Hard or Nightmare as a small sign beside the wave counter. Tap it to read the rule again.
-- While a sandstorm blows it counts the storm down.
local Store = require(script.Parent.Parent.Store)
local Banner = require(script.Parent.Banner)
local HudKit = require(script.Parent.HudKit)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local RunInfo = require(script.Parent.RunInfo)
local TopBar = require(script.Parent.TopBar)

local RuleBadge = {}

local SAND = Color3.fromRGB(255, 206, 120)
local READ = 3.5 -- seconds a banner with a whole sentence stays

local button, icon, text
local iconShown
local rule

local function announce()
	if rule then
		Banner.show(rule.name, { sub = rule.text, color = Kit.colors.orange, time = READ })
	end
end

local function tick()
	local run = Store.get("run")
	local storm = if run then HudKit.left(run.stormUntil) else 0
	button.Visible = run ~= nil and (rule ~= nil or storm > 0)
	if not button.Visible then
		return
	end
	local name = if storm > 0 then "storm" else RunInfo.ruleIcon(rule.id)
	if name ~= iconShown then
		iconShown = name
		if icon then
			icon:Destroy()
		end
		icon = Icons.create(name, 36, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
			Parent = button,
		})
	end
	text.Visible = storm > 0
	text.Text = if storm > 0 then `{math.ceil(storm)}` else ""
	icon.Position = UDim2.new(0.5, if storm > 0 then -18 else 0, 0.5, -2)
end

function RuleBadge.start(root: Frame)
	local strip = TopBar.lifted(root, "Rule", 0, 58)
	button = Kit.button({
		Name = "Rule",
		Text = "",
		Color = Kit.colors.paperDark,
		Position = UDim2.new(0.5, 252, 0, 0),
		Size = UDim2.fromOffset(84, 58),
		Visible = false,
		Parent = strip,
	}, announce)
	text = Kit.title({
		Text = "",
		TextSize = 30,
		TextColor3 = SAND,
		TextWrapped = false,
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -48, 1, -4),
		ZIndex = 3,
		Parent = button,
	})
	local runId
	Store.observe("run", function(run)
		if not run then
			runId, rule = nil, nil
		elseif run.runId ~= runId then
			runId = run.runId
			rule = RunInfo.rule(run.mapId, run.difficultyId)
			-- once at the start of the run, also for who joins halfway
			task.spawn(announce)
		end
		tick()
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			tick()
		end
	end)
end

return RuleBadge
