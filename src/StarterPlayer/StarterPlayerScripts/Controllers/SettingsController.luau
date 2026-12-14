--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local SettingsController = {}

function SettingsController.new()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerSettings")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerSettings"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "SettingsPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.62, 0.62)
	panel.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui

	local reduced = Instance.new("TextButton")
	reduced.Name = "ReducedGore"
	reduced.Position = UDim2.fromScale(0.08, 0.12)
	reduced.Size = UDim2.fromScale(0.84, 0.14)
	reduced.Text = "Reduced Gore: Off"
	reduced.TextScaled = true
	reduced.Font = Enum.Font.GothamBold
	reduced.TextColor3 = Color3.new(1, 1, 1)
	reduced.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
	reduced.Parent = panel

	local reducedOn = false
	reduced.Activated:Connect(function()
		reducedOn = not reducedOn
		reduced.Text = `Reduced Gore: {if reducedOn then "On" else "Off"}`
		NetClient.Fire("Settings/Update", { ReducedGore = reducedOn })
	end)

	local colorblind = Instance.new("TextButton")
	colorblind.Name = "ColorblindMode"
	colorblind.Position = UDim2.fromScale(0.08, 0.32)
	colorblind.Size = UDim2.fromScale(0.84, 0.14)
	colorblind.Text = "Colorblind: None"
	colorblind.TextScaled = true
	colorblind.Font = Enum.Font.GothamBold
	colorblind.TextColor3 = Color3.new(1, 1, 1)
	colorblind.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
	colorblind.Parent = panel

	local modes = { "None", "Deuteranopia", "Protanopia", "Tritanopia" }
	local modeIndex = 1
	colorblind.Activated:Connect(function()
		modeIndex = (modeIndex % #modes) + 1
		local mode = modes[modeIndex]
		colorblind.Text = `Colorblind: {mode}`
		NetClient.Fire("Settings/Update", { ColorblindMode = mode })
	end)

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Position = UDim2.fromScale(0.08, 0.78)
	close.Size = UDim2.fromScale(0.84, 0.14)
	close.Text = "Close"
	close.TextScaled = true
	close.Font = Enum.Font.GothamBold
	close.TextColor3 = Color3.new(1, 1, 1)
	close.BackgroundColor3 = Color3.fromRGB(130, 38, 38)
	close.Parent = panel
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	return gui
end

return SettingsController
