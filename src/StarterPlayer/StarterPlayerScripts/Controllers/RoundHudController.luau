--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local RoundHudController = {}
RoundHudController.__index = RoundHudController

export type RoundHud = {
	Gui: ScreenGui,
	State: TextLabel,
	Timer: TextLabel,
	Role: TextLabel,
	Alive: TextLabel,
	Results: Frame,
	Attack: TextButton,
	Snapshot: any,
	RoleName: string,
}

export type RoundHudController = RoundHud

local function label(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	text: string
): TextLabel
	local result = Instance.new("TextLabel")
	result.Name = name
	result.Position = position
	result.Size = size
	result.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	result.BackgroundTransparency = 0.15
	result.BorderSizePixel = 0
	result.TextColor3 = Color3.fromRGB(255, 255, 255)
	result.Text = text
	result.TextScaled = true
	result.Font = Enum.Font.GothamBold
	result.Parent = parent
	return result
end

function RoundHudController.new(): RoundHudController
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local old = playerGui:FindFirstChild("AsymmetricStalkerHud")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = playerGui

	local state =
		label(gui, "State", UDim2.fromScale(0.02, 0.02), UDim2.fromScale(0.22, 0.055), "Waiting")
	local timer =
		label(gui, "Timer", UDim2.fromScale(0.76, 0.02), UDim2.fromScale(0.22, 0.055), "--")
	local role =
		label(gui, "Role", UDim2.fromScale(0.02, 0.085), UDim2.fromScale(0.22, 0.055), "Role: --")
	local alive =
		label(gui, "Alive", UDim2.fromScale(0.76, 0.085), UDim2.fromScale(0.22, 0.055), "Alive: --")

	local results = Instance.new("Frame")
	results.Name = "Results"
	results.AnchorPoint = Vector2.new(0.5, 0.5)
	results.Position = UDim2.fromScale(0.5, 0.5)
	results.Size = UDim2.fromScale(0.58, 0.38)
	results.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	results.BackgroundTransparency = 0.08
	results.BorderSizePixel = 0
	results.Visible = false
	results.Parent = gui
	label(
		results,
		"ResultsTitle",
		UDim2.fromScale(0.05, 0.08),
		UDim2.fromScale(0.9, 0.22),
		"Round Results"
	)

	local attack = Instance.new("TextButton")
	attack.Name = "ClawAttack"
	attack.AnchorPoint = Vector2.new(1, 1)
	attack.Position = UDim2.fromScale(0.98, 0.93)
	attack.Size = UDim2.fromScale(0.14, 0.14)
	attack.BackgroundColor3 = Color3.fromRGB(130, 38, 38)
	attack.TextColor3 = Color3.fromRGB(255, 255, 255)
	attack.Text = "CLAW"
	attack.TextScaled = true
	attack.Font = Enum.Font.GothamBold
	attack.Visible = false
	attack.Parent = gui

	local hud = setmetatable({
		Gui = gui,
		State = state,
		Timer = timer,
		Role = role,
		Alive = alive,
		Results = results,
		Attack = attack,
		Snapshot = nil,
		RoleName = "",
	}, RoundHudController)

	attack.Activated:Connect(function()
		if hud.RoleName == "Hunter" then
			NetClient.Fire("Combat/Attack", nil)
		end
	end)

	NetClient.On("Round/State", function(payload: any)
		hud:UpdateSnapshot(payload)
	end)
	NetClient.On("Role/Assigned", function(payload: any)
		hud.RoleName = tostring(payload.role or "")
		hud.Role.Text = `Role: {hud.RoleName}`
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
	self.State.Text = tostring(snapshot.State or "Waiting")
	local remains = snapshot.EndsAt
	if type(remains) == "number" then
		local serverTime = snapshot.ServerTime
		local now = if type(serverTime) == "number" then serverTime else os.clock()
		self.Timer.Text = string.format("%d", math.max(0, math.ceil(remains - now)))
	else
		self.Timer.Text = "--"
	end
	if type(snapshot.PlayerCount) == "number" then
		self.Alive.Text = `Alive: {snapshot.PlayerCount}`
	end
	self.Attack.Visible = self.RoleName == "Hunter" and snapshot.State == "HuntPhase"
	if snapshot.State == "RoundOver" then
		self.Results.Visible = true
	elseif snapshot.State == "Intermission" then
		self.Results.Visible = false
	end
end

function RoundHudController.ShowResults(self: any, payload: any)
	if type(payload) ~= "table" then
		return
	end
	self.Results.Visible = true
	local title = self.Results:FindFirstChild("ResultsTitle")
	if title ~= nil and title:IsA("TextLabel") then
		title.Text = tostring(payload.outcome or "Round Results")
	end
end

return RoundHudController
