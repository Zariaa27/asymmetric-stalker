--!strict

-- Lobby game-mode chooser. The server broadcasts the live mode state and this
-- controller only ever sends a choice intent; it never decides that a round can
-- start. The compact pill keeps the current mode visible between rounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local ModeSelectController = {}

local Palette = UiKit.Palette

local ACTIVE_STATES: { [string]: boolean } = {
	LoadingMap = true,
	RoleReveal = true,
	PrepPhase = true,
	HuntPhase = true,
}

function ModeSelectController.new(playerGuiOverride: Instance?)
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local localPlayer = Players.LocalPlayer
	local userId = if localPlayer ~= nil then localPlayer.UserId else 0
	local old = playerGui:FindFirstChild("AsymmetricStalkerMode")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerMode"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 11
	gui.Parent = playerGui

	local pill = UiKit.button(
		gui,
		"ModePill",
		"CHOOSE MODE · TAP",
		UDim2.fromScale(0.5, 0.018),
		UDim2.fromOffset(360, 56),
		Palette.PanelRaised
	)
	pill.AnchorPoint = Vector2.new(0.5, 0)
	UiKit.responsive(pill)

	local panel = UiKit.panel(
		gui,
		"ModePanel",
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromOffset(560, 420),
		Vector2.new(0.5, 0.5)
	)
	panel.Visible = true
	playerGui:SetAttribute("ModePanelOpen", true)
	UiKit.responsive(panel, nil, nil, UDim2.fromScale(0.92, 0.84))

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromScale(0.05, 0.04)
	header.Size = UDim2.fromScale(0.9, 0.12)
	header.BackgroundColor3 = Palette.Accent
	header.BorderSizePixel = 0
	header.Parent = panel
	UiKit.corner(header, UDim.new(0, 10))
	UiKit.gradient(header, Palette.Accent, Palette.Danger, 0)
	UiKit.label(
		header,
		"Title",
		"HOW DO YOU WANT TO PLAY?",
		UDim2.fromScale(0.05, 0.1),
		UDim2.fromScale(0.9, 0.8),
		Palette.Background,
		nil,
		20
	)

	local soloButton = UiKit.button(
		panel,
		"Solo",
		"SOLO\n1 player · AI stalker",
		UDim2.fromScale(0.08, 0.21),
		UDim2.fromScale(0.84, 0.21),
		Palette.Teal,
		Palette.Background,
		18
	)
	local multiplayerButton = UiKit.button(
		panel,
		"Multiplayer",
		"MULTIPLAYER\n4-12 players · live lobby",
		UDim2.fromScale(0.08, 0.45),
		UDim2.fromScale(0.84, 0.21),
		Palette.Violet,
		Palette.Background,
		18
	)

	local status = UiKit.label(
		panel,
		"Status",
		"Choose a mode to ready up",
		UDim2.fromScale(0.08, 0.69),
		UDim2.fromScale(0.84, 0.09),
		Palette.Muted,
		Enum.Font.Gotham,
		14
	)
	status.TextWrapped = true

	local later = UiKit.button(
		panel,
		"Later",
		"Later",
		UDim2.fromScale(0.08, 0.81),
		UDim2.fromScale(0.84, 0.11),
		Palette.PanelRaised,
		Palette.Text,
		16
	)

	local roundState = "WaitingForPlayers"
	local chosenMode: string? = nil
	local soloAvailable = true
	local lastStatus: any = nil

	local function inActiveRound(): boolean
		return ACTIVE_STATES[roundState] == true
	end

	local function setPanelOpen(open: boolean)
		panel.Visible = open
		playerGui:SetAttribute("ModePanelOpen", open)
	end

	local function styleSolo()
		soloButton.BackgroundColor3 = if soloAvailable then Palette.Teal else Palette.PanelSoft
		soloButton.Text = if soloAvailable
			then "SOLO\n1 player · AI stalker"
			else "SOLO\nNeeds an empty server"
		soloButton.TextColor3 = if soloAvailable then Palette.Background else Palette.Muted
	end

	local function applyStatus(payload: any)
		if type(payload) ~= "table" then
			return
		end
		lastStatus = payload

		local choices = if type(payload.choices) == "table" then payload.choices else {}
		local picked = choices[userId]
		chosenMode = if picked == "Solo" or picked == "Multiplayer" then picked else nil
		soloAvailable = payload.soloAvailable == true
		styleSolo()

		local required = if type(payload.required) == "number" then payload.required else 4
		local counts = if type(payload.counts) == "table" then payload.counts else {}
		local readyCount = if type(counts.Multiplayer) == "number" then counts.Multiplayer else 0
		local label = tostring(payload.label or "Waiting for players")
		local mode = tostring(payload.mode or "Waiting")

		if chosenMode == nil then
			if inActiveRound() then
				status.Text = "A round is running. Choose your next mode when it ends."
				pill.Text = "MODE · AFTER ROUND"
				pill.BackgroundColor3 = Palette.PanelRaised
				setPanelOpen(false)
			else
				status.Text = `You are not ready yet. {label}`
				pill.Text = "CHOOSE MODE · TAP"
				pill.BackgroundColor3 = Palette.Accent
				setPanelOpen(true)
			end
			return
		end

		status.Text = label
		if mode == "Solo" then
			pill.Text = "SOLO · CHANGE"
			pill.BackgroundColor3 = Palette.Teal
		elseif mode == "Multiplayer" then
			pill.Text = `MULTI {readyCount}/{required} · CHANGE`
			pill.BackgroundColor3 = Palette.Teal
		else
			pill.Text = `WAITING {readyCount}/{required} · CHANGE`
			pill.BackgroundColor3 = Palette.PanelRaised
		end
		setPanelOpen(false)
	end

	soloButton.Activated:Connect(function()
		if not soloAvailable then
			status.Text = "Solo is only available when you are alone in the server."
			return
		end
		status.Text = "Requesting Solo mode…"
		NetClient.Fire("Round/ChooseMode", { mode = "Solo" })
	end)

	multiplayerButton.Activated:Connect(function()
		status.Text = "Requesting Multiplayer mode…"
		NetClient.Fire("Round/ChooseMode", { mode = "Multiplayer" })
	end)

	pill.Activated:Connect(function()
		if chosenMode == nil and inActiveRound() then
			status.Text = "A round is running. Choose your next mode when it ends."
			setPanelOpen(false)
			return
		end
		setPanelOpen(not panel.Visible)
	end)

	later.Activated:Connect(function()
		setPanelOpen(false)
	end)

	NetClient.On("Round/ModeState", applyStatus)
	NetClient.On("Round/State", function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		roundState = tostring(payload.State or roundState)
		if lastStatus ~= nil then
			applyStatus(lastStatus)
		end
	end)

	return gui
end

return ModeSelectController
