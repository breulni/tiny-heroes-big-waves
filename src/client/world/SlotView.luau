-- The free places while a hero is being placed, and the ring that shows a hero's reach.
local Shared = game:GetService("ReplicatedStorage").Shared
local Maps = require(Shared.config.Maps)
local HeroStats = require(Shared.HeroStats)
local Terrain = require(Shared.Terrain)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Kit = require(script.Parent.Parent.ui.Kit)
local Toast = require(script.Parent.Parent.ui.Toast)
local Detail = require(script.Parent.Detail)
local Boards = require(script.Parent.Boards)
local Effects = require(script.Parent.Effects)
local GroundRing = require(script.Parent.GroundRing)
local Sound = require(script.Parent.Sound)

local SlotView = {}

local FAINT = 0.62

local origin = Vector3.zero
local slots = {}
local boards, lights = {}, {}
local ring: Part? = nil

local map: string? = nil

function SlotView.position(index: number): Vector3
	local lift = if map then Terrain.lift(map, index) else 0
	return origin + Vector3.new(slots[index][1], 0.3 + lift, slots[index][2])
end

function SlotView.high(index: number): boolean
	return map ~= nil and Terrain.isHigh(map, index)
end

-- The ring lies on the ground, also around somebody on a hill.
function SlotView.ring(position: Vector3?, radius: number?)
	if not ring then
		ring = GroundRing.create("RangeRing", Kit.colors.crystal, 1.6)
	end
	local disc = ring :: Part
	if not position or not radius then
		disc.Parent = nil
		return
	end
	GroundRing.place(disc, Vector3.new(position.X, origin.Y + 0.5, position.Z), radius)
	disc.Parent = Effects.folder()
end

local sending = false
local function place(index)
	local selection = Store.get("selection")
	if sending or not selection or selection.kind ~= "place" then
		return
	end
	sending = true
	local ok, result = Api.request("place", { heroId = selection.heroId, slot = index })
	sending = false
	if ok then
		if Store.get("selection") == selection then
			Store.set("selection", nil)
		end
	else
		Toast.show(tostring(result), Kit.colors.red)
		Sound.play("error")
	end
end

local function placingRange(index)
	local selection = Store.get("selection")
	if not selection or selection.kind ~= "place" then
		return nil
	end
	local profile = Store.get("profile")
	local owned = profile and profile.heroes[selection.heroId]
	return HeroStats.form(selection.heroId, 1, owned and owned.trait, SlotView.high(index)).range
end

-- While you build the rings in the stones glow. While you fight an empty stone is a faint worn mark in the ground, so
-- the eye goes to what moves. A stone on a hill stays, it is part of the rock.
local function glow()
	local calm = Store.get("fighting") == true
	local run = Store.get("run")
	local taken = {}
	for _, tower in run and run.towers or {} do
		taken[tower.slot] = true
	end
	for _, arena in workspace:GetChildren() do
		local stones = string.sub(arena.Name, 1, 6) == "Arena_" and arena:FindFirstChild("Slots")
		for _, pad in stones and stones:GetChildren() or {} do
			local index = tonumber(pad.Name)
			local quiet = calm and index ~= nil and not taken[index] and not SlotView.high(index)
			pad.LocalTransparencyModifier = if quiet then 1 else 0
			for _, part in pad:GetChildren() do
				if part.Name == "Rune" then
					part.Transparency = if calm then 1 else 0
				elseif part.Name == "Top" then
					part.LocalTransparencyModifier = if not quiet
						then 0
						elseif Detail.isLean() then 1
						else FAINT
				end
			end
		end
	end
end

local function addBoard(index)
	local position = SlotView.position(index)
	local at = position + Vector3.new(0, 1, 0)
	local board, button = Boards.create("Slot" .. index, at, UDim2.fromScale(8, 8), function()
		place(index)
	end)
	local dot = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.66, 0.66),
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.25,
		Parent = button,
	}, {
		Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Kit.stroke(Kit.colors.gold, 3),
	})
	Kit.make("TextLabel", {
		Text = "+",
		TextScaled = true,
		FontFace = Kit.fontBold,
		TextColor3 = Kit.colors.gold,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = dot,
	})
	button.MouseEnter:Connect(function()
		local range = placingRange(index)
		if range then
			SlotView.ring(position, range)
		end
	end)
	board.Enabled = false
	boards[index] = board
	local light = GroundRing.create(
		"SlotLight",
		if SlotView.high(index) then Kit.colors.crystal else Kit.colors.gold,
		5
	)
	GroundRing.place(light, position + Vector3.new(0, 0.15, 0), 3.4)
	lights[index] = light
end

function SlotView.reset(mapId: string?, arenaOrigin: Vector3?)
	for index, board in boards do
		board:Destroy()
		lights[index]:Destroy()
	end
	boards, lights = {}, {}
	SlotView.ring(nil)
	if not mapId then
		return
	end
	origin, slots, map = arenaOrigin :: Vector3, Maps.defs[mapId].slots, mapId
	for index in slots do
		addBoard(index)
	end
	task.delay(1, function()
		glow()
	end)
end

-- placing = the player holds a hero; taken = set of slot indices that are in use.
function SlotView.show(placing: boolean, taken: { [number]: boolean })
	for index, board in boards do
		local free = placing and not taken[index]
		board.Enabled = free
		lights[index].Parent = if free then Effects.folder() else nil
	end
end

Store.observe("fighting", glow)
local towers = -1
Store.observe("run", function(run)
	local count = 0
	for _ in run and run.towers or {} do
		count += 1
	end
	if count ~= towers then
		towers = count
		glow()
	end
end)

return SlotView
