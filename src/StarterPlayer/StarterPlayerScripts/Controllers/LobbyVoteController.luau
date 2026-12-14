--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local LobbyVoteController = {}

local Palette = UiKit.Palette

type MapMeta = {
	Name: string,
	Short: string,
	Glyph: string,
	Color: Color3,
}

local mapOrder = {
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

local mapMeta: { [string]: MapMeta } = {
	BlackwoodManor = {
		Name = "Blackwood Manor",
		Short = "Manor",
		Glyph = "B",
		Color = Color3.fromRGB(214, 126, 82),
	},
	AbandonedAsylum = {
		Name = "Abandoned Asylum",
		Short = "Asylum",
		Glyph = "A",
		Color = Color3.fromRGB(122, 196, 164),
	},
	FloodedCatacombs = {
		Name = "Flooded Catacombs",
		Short = "Crypts",
		Glyph = "C",
		Color = Color3.fromRGB(78, 176, 186),
	},
	FogwoodCamp = {
		Name = "Fogwood Camp",
		Short = "Camp",
		Glyph = "F",
		Color = Color3.fromRGB(220, 154, 82),
	},
	SilentObservatory = {
		Name = "Silent Observatory",
		Short = "Observ.",
		Glyph = "O",
		Color = Color3.fromRGB(152, 126, 232),
	},
	DrownedCarnival = {
		Name = "Drowned Carnival",
		Short = "Carnival",
		Glyph = "D",
		Color = Color3.fromRGB(236, 108, 148),
	},
	AshenChapel = {
		Name = "Ashen Chapel",
		Short = "Chapel",
		Glyph = "H",
		Color = Color3.fromRGB(226, 178, 96),
	},
	UndergroundStation = {
		Name = "The Underground Station",
		Short = "Station",
		Glyph = "U",
		Color = Color3.fromRGB(232, 194, 82),
	},
	RedForest = {
		Name = "Red Forest",
		Short = "Forest",
		Glyph = "R",
		Color = Color3.fromRGB(224, 82, 82),
	},
	DeadMotel = {
		Name = "Dead Motel",
		Short = "Motel",
		Glyph = "M",
		Color = Color3.fromRGB(240, 104, 158),
	},
	SnowboundLaboratory = {
		Name = "Snowbound Laboratory",
		Short = "Lab",
		Glyph = "S",
		Color = Color3.fromRGB(100, 188, 226),
	},
	HollowMines = {
		Name = "The Hollow Mines",
		Short = "Mines",
		Glyph = "W",
		Color = Color3.fromRGB(230, 160, 74),
	},
}

function LobbyVoteController.new(playerGuiOverride: Instance?)
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerVote")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerVote"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 8
	gui.Parent = playerGui

	local panel = UiKit.panel(
		gui,
		"VotePanel",
		UDim2.fromScale(0.982, 0.52),
		UDim2.fromScale(0.34, 0.84),
		Vector2.new(1, 0.5)
	)
	panel.Visible = false

	UiKit.label(
		panel,
		"VoteTitle",
		"VOTE A MAP",
		UDim2.fromScale(0.06, 0.025),
		UDim2.fromScale(0.88, 0.055),
		Palette.Accent
	)
	UiKit.label(
		panel,
		"VoteHint",
		"Pick the next horror",
		UDim2.fromScale(0.06, 0.078),
		UDim2.fromScale(0.88, 0.04),
		Palette.Muted,
		Enum.Font.Gotham
	)

	local pityPill = UiKit.pill(
		panel,
		"PityMeter",
		UDim2.fromScale(0.06, 0.13),
		UDim2.fromScale(0.88, 0.062),
		Color3.fromRGB(76, 34, 40)
	)
	local pity = UiKit.label(
		pityPill,
		"PityText",
		"HUNTER CHANCE --%",
		UDim2.fromScale(0.05, 0.1),
		UDim2.fromScale(0.9, 0.8),
		Color3.fromRGB(255, 216, 210)
	)

	local list = Instance.new("Frame")
	list.Name = "MapList"
	list.Position = UDim2.fromScale(0.035, 0.21)
	list.Size = UDim2.fromScale(0.93, 0.69)
	list.BackgroundTransparency = 1
	list.Parent = panel

	local buttons: { [string]: TextButton } = {}
	local voteValues: { [string]: TextLabel } = {}
	local selectedId: string? = nil

	for index, mapId in mapOrder do
		local meta = mapMeta[mapId]
		local column = (index - 1) % 2
		local row = math.floor((index - 1) / 2)
		local card = UiKit.button(
			list,
			mapId,
			"",
			UDim2.fromScale(column * 0.49, row * 0.164),
			UDim2.fromScale(0.47, 0.145),
			Palette.PanelSoft
		)
		card.AutoButtonColor = false
		local gradient = card:FindFirstChildOfClass("UIGradient")
		if gradient ~= nil then
			gradient.Color =
				ColorSequence.new(meta.Color:Lerp(Palette.Panel, 0.62), Color3.fromRGB(32, 28, 42))
		end
		local stroke = card:FindFirstChildOfClass("UIStroke")
		if stroke ~= nil then
			stroke.Color = meta.Color
			stroke.Transparency = 0.55
		end

		local badge = UiKit.iconBadge(card, meta.Glyph, meta.Color, 25, UDim2.fromOffset(7, 0))
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 7, 0.5, 0)

		UiKit.label(
			card,
			"MapName",
			meta.Short,
			UDim2.new(0, 38, 0.1, 0),
			UDim2.fromScale(0.58, 0.48),
			Palette.Text
		)
		local count = UiKit.label(
			card,
			"Votes",
			"0",
			UDim2.fromScale(0.58, 0.56),
			UDim2.fromScale(0.36, 0.34),
			meta.Color
		)
		count.TextXAlignment = Enum.TextXAlignment.Right
		voteValues[mapId] = count

		card.Activated:Connect(function()
			selectedId = mapId
			for id, button in buttons do
				local buttonStroke = button:FindFirstChildOfClass("UIStroke")
				if buttonStroke ~= nil then
					buttonStroke.Transparency = if id == selectedId then 0 else 0.55
					buttonStroke.Thickness = if id == selectedId then 2 else 1
				end
			end
			NetClient.Fire("Round/Vote", { mapId = mapId })
		end)
		buttons[mapId] = card
	end

	UiKit.label(
		panel,
		"VoteFooter",
		"Votes reset each round",
		UDim2.fromScale(0.06, 0.93),
		UDim2.fromScale(0.88, 0.04),
		Palette.Muted,
		Enum.Font.Gotham
	)

	local function setVisible(visible: boolean)
		if panel.Visible == visible then
			return
		end
		if visible then
			panel.Visible = true
			panel.Position = UDim2.fromScale(1.02, 0.52)
			TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
				Position = UDim2.fromScale(0.982, 0.52),
			}):Play()
		else
			panel.Visible = false
		end
	end

	NetClient.On("Round/State", function(payload: any)
		setVisible(type(payload) == "table" and payload.State == "Intermission")
	end)
	NetClient.On("Round/VoteUpdate", function(payload: any)
		if type(payload) ~= "table" or type(payload.tally) ~= "table" then
			return
		end
		for mapId, count in voteValues do
			count.Text = tostring(payload.tally[mapId] or 0)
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
		pity.Text = `HUNTER CHANCE {chance}%`
	end)

	return gui
end

return LobbyVoteController
