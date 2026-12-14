--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local SettingsController = {}

local Palette = UiKit.Palette

function SettingsController.new(playerGuiOverride: Instance?)
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerSettings")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerSettings"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	gui.Parent = playerGui

	-- Side-mounted gear, clear of the timer and the right-side action rail.
	local gear = UiKit.button(
		gui,
		"SettingsButton",
		"≡",
		UDim2.fromScale(0.985, 0.205),
		UDim2.fromOffset(56, 56),
		Palette.PanelRaised
	)
	gear.AnchorPoint = Vector2.new(1, 0.5)
	UiKit.setCorner(gear, UDim.new(1, 0))
	gear.TextSize = 24

	local panel = UiKit.panel(
		gui,
		"SettingsPanel",
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.54, 0.52),
		Vector2.new(0.5, 0.5)
	)
	panel.Visible = false

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromScale(0.05, 0.045)
	header.Size = UDim2.fromScale(0.9, 0.13)
	header.BackgroundColor3 = Palette.Accent
	header.BorderSizePixel = 0
	header.Parent = panel
	UiKit.corner(header, UDim.new(0, 10))
	UiKit.gradient(header, Palette.Accent, Palette.Violet, 0)
	UiKit.label(
		header,
		"Title",
		"SETTINGS",
		UDim2.fromScale(0.05, 0.1),
		UDim2.fromScale(0.9, 0.8),
		Palette.Background
	)

	UiKit.label(
		panel,
		"SettingsHint",
		"Changes apply instantly",
		UDim2.fromScale(0.08, 0.2),
		UDim2.fromScale(0.84, 0.05),
		Palette.Muted,
		Enum.Font.Gotham
	)

	local reduced = UiKit.button(
		panel,
		"ReducedGore",
		"✓  Reduced Gore: Off",
		UDim2.fromScale(0.08, 0.3),
		UDim2.fromScale(0.84, 0.12),
		Palette.PanelSoft
	)
	local reducedOn = false
	reduced.Activated:Connect(function()
		reducedOn = not reducedOn
		reduced.Text = `✓  Reduced Gore: {if reducedOn then "On" else "Off"}`
		reduced.BackgroundColor3 = if reducedOn then Palette.Teal else Palette.PanelSoft
		NetClient.Fire("Settings/Update", { ReducedGore = reducedOn })
	end)

	local colorblind = UiKit.button(
		panel,
		"ColorblindMode",
		"◐  Colorblind: None",
		UDim2.fromScale(0.08, 0.45),
		UDim2.fromScale(0.84, 0.12),
		Palette.PanelSoft
	)
	local modes = { "None", "Deuteranopia", "Protanopia", "Tritanopia" }
	local modeIndex = 1
	colorblind.Activated:Connect(function()
		modeIndex = (modeIndex % #modes) + 1
		local mode = modes[modeIndex]
		colorblind.Text = `◐  Colorblind: {mode}`
		NetClient.Fire("Settings/Update", { ColorblindMode = mode })
	end)

	UiKit.label(
		panel,
		"FlashlightHint",
		"In a round: press F or the LIGHT button",
		UDim2.fromScale(0.08, 0.62),
		UDim2.fromScale(0.84, 0.07),
		Palette.Muted,
		Enum.Font.Gotham
	)

	local close = UiKit.button(
		panel,
		"Close",
		"Close",
		UDim2.fromScale(0.08, 0.78),
		UDim2.fromScale(0.84, 0.12),
		Palette.Danger
	)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	local function setOpen(open: boolean)
		if open then
			panel.Visible = true
			panel.Size = UDim2.fromScale(0.4, 0.4)
			TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
				Size = UDim2.fromScale(0.54, 0.52),
			}):Play()
		else
			panel.Visible = false
		end
	end

	gear.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)

	return gui
end

return SettingsController
