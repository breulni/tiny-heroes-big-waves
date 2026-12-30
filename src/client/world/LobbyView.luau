-- Brings the lobby island to life: heroes on pedestals, prompts at the portal, shrine and stall, the weekly board.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Heroes = require(ReplicatedStorage.Shared.config.Heroes)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local HeroModels = require(ReplicatedStorage.Shared.models.HeroModels)
local Store = require(script.Parent.Parent.Store)
local Api = require(script.Parent.Parent.Api)
local Kit = require(script.Parent.Parent.ui.Kit)

local LobbyView = {}

local BOARD_REFRESH = 90
local PROMPTS = {
	PlayPortal = { "Play", "Choose a map" },
	SummonShrine = { "Summon", "Summon heroes" },
	ShopStall = { "Shop", "Open shop" },
}

local function addPrompts(lobby)
	for partName, info in PROMPTS do
		local part = lobby:FindFirstChild(partName, true)
		if part then
			local prompt = Kit.make("ProximityPrompt", {
				ActionText = info[2],
				ObjectText = "",
				MaxActivationDistance = 14,
				RequiresLineOfSight = false,
				Parent = part,
			})
			prompt.Triggered:Connect(function()
				if not Store.get("run") then
					Store.set("screen", info[1])
				end
			end)
		end
	end
end

local function addHeroes(lobby)
	local pedestals = lobby:FindFirstChild("HeroPedestals", true)
	for index, heroId in Heroes.ORDER do
		local pedestal = pedestals and pedestals:FindFirstChild(heroId)
		if pedestal then
			-- Mixed forms show at a glance that heroes grow.
			local model = HeroModels.build(heroId, if index % 3 == 0 then 4 else 2 + index % 2)
			model:PivotTo(pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2, 0))
			model.Parent = pedestals
		end
	end
end

local function addBoard(lobby)
	local part = lobby:FindFirstChild("EndlessBoard", true)
	if not part then
		return
	end
	local gui = Kit.make("SurfaceGui", {
		Name = "EndlessBoardGui",
		Adornee = part,
		Face = Enum.NormalId.Front,
		ResetOnSpawn = false,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local title = Kit.label({
		Text = "This week",
		FontFace = Kit.fontBold,
		TextSize = 44,
		Size = UDim2.new(1, 0, 0, 60),
		TextColor3 = Kit.colors.white,
		Parent = gui,
	})
	local list = Kit.make(
		"Frame",
		{
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(20, 66),
			Size = UDim2.new(1, -40, 1, -76),
			Parent = gui,
		},
		{ Kit.make("UIListLayout", { Padding = UDim.new(0, 2) }) }
	)
	task.spawn(function()
		while true do
			if not Store.get("run") then
				local ok, board = Api.request("endlessBoard")
				if ok then
					local lobbyState = Store.get("lobby")
					local map = lobbyState and Maps.get(lobbyState.endlessMap)
					title.Text = "This week: " .. (if map then map.name else "Endless")
					Kit.clear(list)
					for i = 1, 8 do
						local entry = board.entries[i]
						if entry then
							Kit.label({
								Text = `{i}.  {entry.name}   wave {entry.score}`,
								TextSize = 32,
								Size = UDim2.new(1, 0, 0, 38),
								TextColor3 = Kit.colors.white,
								TextXAlignment = Enum.TextXAlignment.Left,
								Parent = list,
							})
						end
					end
					if #board.entries == 0 then
						Kit.label({
							Text = "Nobody yet. Be the first!",
							TextSize = 34,
							Size = UDim2.new(1, 0, 0, 60),
							TextColor3 = Kit.colors.white,
							Parent = list,
						})
					end
				end
			end
			task.wait(BOARD_REFRESH)
		end
	end)
end

function LobbyView.start()
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby")
		addPrompts(lobby)
		addHeroes(lobby)
		addBoard(lobby)
	end)
end

return LobbyView
