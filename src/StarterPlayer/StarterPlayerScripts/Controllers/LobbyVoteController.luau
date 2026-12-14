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
		UDim2.fromScale(0.982, 0.61),
		UDim2.fromScale(0.34, 0.70),
		Vector2.new(1, 0.5)
	)
	panel.Visible = false
	UiKit.responsive(panel, nil, nil, UDim2.fromScale(0.72, 0.84))

	UiKit.label(
		panel,
		"VoteTitle",
		"VOTE A MAP",
		UDim2.fromScale(0.06, 0.025),
		UDim2.fromScale(0.76, 0.055),
		Palette.Accent,
		nil,
		18
	)
	UiKit.label(
		panel,
		"VoteHint",
		"Pick the next horror",
		UDim2.fromScale(0.06, 0.078),
		UDim2.fromScale(0.88, 0.04),
		Palette.Muted,
		Enum.Font.Gotham,
		12
	)

	local closeVote = UiKit.button(
		panel,
		"CloseVote",
		"×",
		UDim2.fromScale(0.955, 0.025),
		UDim2.fromOffset(54, 54),
		Palette.PanelRaised,
		Palette.Text,
		16
	)
	closeVote.AnchorPoint = Vector2.new(1, 0)
	closeVote.Activated:Connect(function()
		panel.Visible = false
	end)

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
		Color3.fromRGB(255, 216, 210),
		nil,
		14
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "MapList"
	list.Position = UDim2.fromScale(0.035, 0.21)
	list.Size = UDim2.fromScale(0.93, 0.69)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = Palette.Muted
	list.ScrollBarImageTransparency = 0.35
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel

	local grid = Instance.new("UIGridLayout")
	grid.Name = "MapGrid"
	grid.CellSize = UDim2.new(0.5, -4, 0, 54)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = 2
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local buttons: { [string]: TextButton } = {}
	local voteValues: { [string]: TextLabel } = {}
	local selectedId: string? = nil

	for index, mapId in mapOrder do
		local meta = mapMeta[mapId]
		local card = UiKit.button(
			list,
			mapId,
			"",
			UDim2.fromOffset(0, 0),
			UDim2.fromOffset(0, 54),
			Palette.PanelSoft
		)
		card.LayoutOrder = index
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

		local badge = UiKit.iconBadge(card, meta.Glyph, meta.Color, 26, UDim2.fromOffset(7, 0))
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 7, 0.5, 0)

		UiKit.label(
			card,
			"MapName",
			meta.Short,
			UDim2.new(0, 38, 0.12, 0),
			UDim2.new(0.78, -38, 0.5, 0),
			Palette.Text
		)
		local count = UiKit.label(
			card,
			"Votes",
			"0",
			UDim2.fromScale(0.8, 0.5),
			UDim2.fromScale(0.16, 0.34),
			meta.Color,
			nil,
			14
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
		Enum.Font.Gotham,
		12
	)

	local function setVisible(visible: boolean)
		if panel.Visible == visible then
			return
		end
		if visible then
			panel.Visible = true
			panel.Position = UDim2.fromScale(1.02, 0.61)
			TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
				Position = UDim2.fromScale(0.982, 0.61),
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
