--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local LobbyVoteController = {}

local mapNames = {
	BlackwoodManor = "Blackwood Manor",
	AbandonedAsylum = "Abandoned Asylum",
	FloodedCatacombs = "Flooded Catacombs",
	FogwoodCamp = "Fogwood Camp",
	SilentObservatory = "Silent Observatory",
	DrownedCarnival = "Drowned Carnival",
	AshenChapel = "Ashen Chapel",
	UndergroundStation = "Underground Station",
	RedForest = "Red Forest",
	DeadMotel = "Dead Motel",
	SnowboundLaboratory = "Snowbound Laboratory",
	HollowMines = "Hollow Mines",
}

function LobbyVoteController.new()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerVote")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerVote"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "VotePanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.78)
	panel.Size = UDim2.fromScale(0.82, 0.16)
	panel.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	panel.BackgroundTransparency = 0.12
	panel.Visible = false
	panel.Parent = gui

	local pity = Instance.new("TextLabel")
	pity.Name = "PityMeter"
	pity.Position = UDim2.fromScale(0.02, 0.08)
	pity.Size = UDim2.fromScale(0.20, 0.84)
	pity.BackgroundColor3 = Color3.fromRGB(70, 32, 32)
	pity.Text = "Hunter chance: --"
	pity.TextColor3 = Color3.fromRGB(255, 255, 255)
	pity.TextScaled = true
	pity.Font = Enum.Font.GothamBold
	pity.Parent = panel

	local buttons: { [string]: TextButton } = {}
	local list = {
		"BlackwoodManor",
		"AbandonedAsylum",
		"FloodedCatacombs",
		"FogwoodCamp",
		"SilentObservatory",
		"DrownedCarnival",
		"AshenChapel",
		"UndergroundStation",
		"RedForest",
		"DeadMotel",
		"SnowboundLaboratory",
		"HollowMines",
	}
	for index, mapId in list do
		local column = (index - 1) % 6
		local row = math.floor((index - 1) / 6)
		local button = Instance.new("TextButton")
		button.Name = mapId
		button.Position = UDim2.fromScale(0.24 + column * 0.12, 0.10 + row * 0.40)
		button.Size = UDim2.fromScale(0.10, 0.32)
		button.BackgroundColor3 = Color3.fromRGB(42, 42, 48)
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
		button.TextScaled = true
		button.Font = Enum.Font.GothamBold
		button.Text = mapNames[mapId] or mapId
		button.Parent = panel
		button.Activated:Connect(function()
			NetClient.Fire("Round/Vote", { mapId = mapId })
		end)
		buttons[mapId] = button
	end

	NetClient.On("Round/State", function(payload: any)
		panel.Visible = type(payload) == "table" and payload.State == "Intermission"
	end)
	NetClient.On("Round/VoteUpdate", function(payload: any)
		if type(payload) ~= "table" or type(payload.tally) ~= "table" then
			return
		end
		for mapId, button in buttons do
			button.Text = `{mapNames[mapId] or mapId} [{payload.tally[mapId] or 0}]`
		end
	end)
	NetClient.On("Profile/Sync", function(payload: any)
		if
			type(payload) ~= "table"
			or type(payload.data) ~= "table"
			or type(payload.data.Pity) ~= "table"
		then
			return
		end
		local pityData = payload.data.Pity
		local missed = pityData.MissedHunterRounds or 0
		local volunteered = pityData.VolunteerBoostActive == true
		local chance = math.clamp(
			math.floor((1 + missed * 0.55 + (if volunteered then 2.5 else 0)) * 8 + 0.5),
			0,
			100
		)
		pity.Text = `Hunter chance: {chance}%`
	end)

	return gui
end

return LobbyVoteController
