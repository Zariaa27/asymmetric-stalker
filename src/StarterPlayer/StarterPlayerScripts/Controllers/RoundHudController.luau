--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlashlightController = require(script.Parent.FlashlightController)
local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local RoundHudController = {}
RoundHudController.__index = RoundHudController

local Palette = UiKit.Palette

export type RoundHud = {
	Gui: ScreenGui,
	State: TextLabel,
	Timer: TextLabel,
	Role: TextLabel,
	Alive: TextLabel,
	Results: Frame,
	Attack: TextButton,
	Flashlight: TextButton,
	Snapshot: any,
	RoleName: string,
	StateCard: Frame,
	RoleCard: Frame,
	ActionRail: Frame,
	ResultsTitle: TextLabel,
}

export type RoundHudController = RoundHud

local STATE_COLORS: { [string]: Color3 } = {
	WaitingForPlayers = Palette.Muted,
	Intermission = Palette.Accent,
	HuntPhase = Palette.Danger,
	RoundOver = Palette.Teal,
	Cleanup = Palette.Violet,
}

local function stateColor(state: string): Color3
	return STATE_COLORS[state] or Palette.Muted
end

local function card(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	anchor: Vector2?
): Frame
	local frame = UiKit.panel(parent, name, position, size, anchor)
	frame.BackgroundTransparency = 0.06
	return frame
end

local function actionButton(
	parent: Instance,
	name: string,
	text: string,
	position: UDim2,
	color: Color3,
	size: number
): TextButton
	local button = UiKit.button(parent, name, text, position, UDim2.fromOffset(size, size), color)
	button.AnchorPoint = Vector2.new(1, 0.5)
	UiKit.setCorner(button, UDim.new(1, 0))
	return button
end

function RoundHudController.new(playerGuiOverride: Instance?): RoundHudController
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")

	local old = playerGui:FindFirstChild("AsymmetricStalkerHud")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 10
	gui.Parent = playerGui

	-- A single scaled stack keeps status cards together instead of letting each
	-- card drift independently as the viewport changes.
	local statusStack = Instance.new("Frame")
	statusStack.Name = "StatusStack"
	statusStack.Position = UDim2.fromOffset(14, 14)
	statusStack.Size = UDim2.fromOffset(360, 184)
	statusStack.BackgroundTransparency = 1
	statusStack.Parent = gui
	local statusLayout = Instance.new("UIListLayout")
	statusLayout.FillDirection = Enum.FillDirection.Vertical
	statusLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	statusLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	statusLayout.Padding = UDim.new(0, 8)
	statusLayout.SortOrder = Enum.SortOrder.LayoutOrder
	statusLayout.Parent = statusStack
	UiKit.responsive(statusStack)

	local stateCard =
		card(statusStack, "StateCard", UDim2.fromOffset(0, 0), UDim2.fromOffset(360, 64))
	stateCard.LayoutOrder = 1
	local stateIcon = UiKit.iconBadge(stateCard, "◆", Palette.Accent, 30, UDim2.fromOffset(10, 0))
	stateIcon.AnchorPoint = Vector2.new(0, 0.5)
	stateIcon.Position = UDim2.new(0, 10, 0.5, 0)
	local state = UiKit.label(
		stateCard,
		"State",
		"WAITING",
		UDim2.new(0, 50, 0.12, 0),
		UDim2.new(1, -58, 0.76, 0),
		Palette.Text,
		nil,
		18
	)

	local roleCard =
		card(statusStack, "RoleCard", UDim2.fromOffset(0, 0), UDim2.fromOffset(310, 54))
	roleCard.LayoutOrder = 2
	local roleIcon = UiKit.iconBadge(roleCard, "●", Palette.Hider, 24, UDim2.fromOffset(8, 0))
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.Position = UDim2.new(0, 10, 0.5, 0)
	local role = UiKit.label(
		roleCard,
		"Role",
		"HIDER",
		UDim2.new(0, 42, 0.1, 0),
		UDim2.new(1, -50, 0.8, 0),
		Palette.Hider,
		nil,
		16
	)

	local aliveCard =
		card(statusStack, "AliveCard", UDim2.fromOffset(0, 0), UDim2.fromOffset(260, 48))
	aliveCard.LayoutOrder = 3
	local aliveIcon = UiKit.iconBadge(aliveCard, "▲", Palette.Violet, 22, UDim2.fromOffset(8, 0))
	aliveIcon.AnchorPoint = Vector2.new(0, 0.5)
	aliveIcon.Position = UDim2.new(0, 10, 0.5, 0)
	local alive = UiKit.label(
		aliveCard,
		"Alive",
		"ALIVE --",
		UDim2.new(0, 38, 0.1, 0),
		UDim2.new(1, -46, 0.8, 0),
		Palette.Text,
		nil,
		15
	)

	-- Top-right timer card.
	local timerCard = card(
		gui,
		"TimerCard",
		UDim2.fromScale(0.982, 0.02),
		UDim2.fromOffset(210, 90),
		Vector2.new(1, 0)
	)
	UiKit.responsive(timerCard)
	local timer = UiKit.label(
		timerCard,
		"Timer",
		"--",
		UDim2.fromScale(0.04, 0.06),
		UDim2.fromScale(0.92, 0.64),
		Palette.Text,
		Enum.Font.GothamBlack,
		30
	)
	UiKit.label(
		timerCard,
		"TimerCaption",
		"REMAINING",
		UDim2.fromScale(0.06, 0.7),
		UDim2.fromScale(0.88, 0.26),
		Palette.Muted,
		Enum.Font.Gotham,
		12
	)

	-- Right-side action rail keeps controls under the right thumb instead of the bottom bar.
	local actionRail = Instance.new("Frame")
	actionRail.Name = "ActionRail"
	actionRail.AnchorPoint = Vector2.new(1, 0.5)
	actionRail.Position = UDim2.fromScale(0.985, 0.63)
	actionRail.Size = UDim2.fromOffset(76, 150)
	actionRail.BackgroundTransparency = 1
	actionRail.Visible = false
	actionRail.Parent = gui
	UiKit.responsive(actionRail)

	local attack = actionButton(
		actionRail,
		"ClawAttack",
		"×\nCLAW",
		UDim2.fromScale(1, 0.2),
		Palette.Danger,
		70
	)
	attack.Visible = false

	local flashlight = actionButton(
		actionRail,
		"Flashlight",
		"●\nLIGHT",
		UDim2.fromScale(1, 0.78),
		Palette.Gold,
		66
	)
	flashlight.Visible = false

	local results = card(
		gui,
		"Results",
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromOffset(680, 430),
		Vector2.new(0.5, 0.5)
	)
	results.Visible = false
	UiKit.responsive(results)
	local resultsHeader = Instance.new("Frame")
	resultsHeader.Name = "ResultsHeader"
	resultsHeader.Size = UDim2.fromScale(1, 0.34)
	resultsHeader.BackgroundColor3 = Palette.Teal
	resultsHeader.BorderSizePixel = 0
	resultsHeader.Parent = results
	UiKit.corner(resultsHeader, UDim.new(0, 16))
	UiKit.gradient(resultsHeader, Palette.Teal, Palette.Violet, 0)
	local resultsTitle = UiKit.label(
		resultsHeader,
		"ResultsTitle",
		"Round Results",
		UDim2.fromScale(0.06, 0.16),
		UDim2.fromScale(0.88, 0.68),
		Palette.Background,
		nil,
		24
	)
	UiKit.label(
		results,
		"ResultsHint",
		"Next round begins in the lobby",
		UDim2.fromScale(0.08, 0.46),
		UDim2.fromScale(0.84, 0.2),
		Palette.Muted,
		Enum.Font.Gotham,
		14
	)
	UiKit.label(
		results,
		"ResultsStats",
		"Vote for the next map during intermission",
		UDim2.fromScale(0.08, 0.68),
		UDim2.fromScale(0.84, 0.18),
		Palette.Text,
		Enum.Font.Gotham,
		14
	)

	local hud = setmetatable({
		Gui = gui,
		State = state,
		Timer = timer,
		Role = role,
		Alive = alive,
		Results = results,
		Attack = attack,
		Flashlight = flashlight,
		Snapshot = nil,
		RoleName = "",
		StateCard = stateCard,
		RoleCard = roleCard,
		ActionRail = actionRail,
		ResultsTitle = resultsTitle,
	}, RoundHudController)

	local function setFlashlightVisual(active: boolean)
		flashlight.Text = if active then "●\nON" else "●\nLIGHT"
		flashlight.BackgroundColor3 = if active then Palette.Warm else Palette.Gold
	end

	FlashlightController.SetChangedCallback(setFlashlightVisual)
	FlashlightController.Start()

	attack.Activated:Connect(function()
		if hud.RoleName == "Hunter" then
			NetClient.Fire("Combat/Attack", nil)
		end
	end)
	flashlight.Activated:Connect(function()
		FlashlightController.Toggle()
		setFlashlightVisual(FlashlightController.IsEnabled())
	end)

	NetClient.On("Round/State", function(payload: any)
		hud:UpdateSnapshot(payload)
	end)
	NetClient.On("Role/Assigned", function(payload: any)
		hud.RoleName = tostring(payload.role or "")
		hud.Role.Text = string.upper(hud.RoleName)
		local color = if hud.RoleName == "Hunter" then Palette.Hunter else Palette.Hider
		hud.Role.TextColor3 = color
		local badge = hud.RoleCard:FindFirstChild("IconBadge")
		if badge ~= nil and badge:IsA("Frame") then
			badge.BackgroundColor3 = color
		end
		hud.Attack.Visible = hud.RoleName == "Hunter"
			and hud.Snapshot ~= nil
			and hud.Snapshot.State == "HuntPhase"
	end)
	NetClient.On("Round/Results", function(payload: any)
		hud:ShowResults(payload)
	end)

	return hud
end

function RoundHudController.UpdateSnapshot(self: any, snapshot: any)
	if type(snapshot) ~= "table" then
		return
	end
	self.Snapshot = snapshot
	local state = tostring(snapshot.State or "Waiting")
	local color = stateColor(state)
	self.State.Text = string.upper(state)
	self.State.TextColor3 = color
	self.StateCard.BackgroundColor3 = color:Lerp(Palette.Panel, 0.82)

	local remains = snapshot.EndsAt
	if type(remains) == "number" then
		local serverTime = snapshot.ServerTime
		local now = if type(serverTime) == "number" then serverTime else os.clock()
		local seconds = math.max(0, math.ceil(remains - now))
		self.Timer.Text = string.format("%d", seconds)
		self.Timer.TextColor3 = if seconds <= 30 then Palette.Danger else Palette.Text
	else
		self.Timer.Text = "--"
	end

	if type(snapshot.PlayerCount) == "number" then
		self.Alive.Text = `ALIVE {snapshot.PlayerCount}`
	end

	local inHunt = state == "HuntPhase"
	self.ActionRail.Visible = inHunt
	self.Attack.Visible = inHunt and self.RoleName == "Hunter"
	self.Flashlight.Visible = inHunt
	FlashlightController.SetAvailable(inHunt)

	if state == "RoundOver" then
		self.Results.Visible = true
	elseif state == "Intermission" or state == "WaitingForPlayers" then
		self.Results.Visible = false
	end
end

function RoundHudController.ShowResults(self: any, payload: any)
	if type(payload) ~= "table" then
		return
	end
	self.Results.Visible = true
	local outcome = tostring(payload.outcome or "Round Results")
	self.ResultsTitle.Text = outcome
	local header = self.Results:FindFirstChild("ResultsHeader")
	if header ~= nil and header:IsA("Frame") then
		local color = if string.find(string.lower(outcome), "hider") ~= nil
			then Palette.Teal
			elseif string.find(string.lower(outcome), "hunter") ~= nil then Palette.Danger
			else Palette.Violet
		local gradient = header:FindFirstChildOfClass("UIGradient")
		if gradient ~= nil then
			gradient.Color = ColorSequence.new(color, color:Lerp(Palette.Violet, 0.35))
		end
		header.BackgroundColor3 = color
	end
end

return RoundHudController
