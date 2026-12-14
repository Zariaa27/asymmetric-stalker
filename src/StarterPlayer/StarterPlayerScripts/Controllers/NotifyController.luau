--!strict

-- Small local toast surface for server-owned feedback. This makes button outcomes,
-- mode changes, and hiding errors visible without adding a response remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local NotifyController = {}

local COLORS: { [string]: Color3 } = {
	success = Color3.fromRGB(66, 156, 122),
	info = Color3.fromRGB(66, 118, 166),
	warn = Color3.fromRGB(176, 112, 62),
	zone = Color3.fromRGB(172, 70, 82),
}

function NotifyController.new(playerGuiOverride: Instance?)
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerNotify")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerNotify"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = playerGui

	local toast = UiKit.panel(
		gui,
		"Toast",
		UDim2.fromScale(0.5, 0.12),
		UDim2.fromScale(0.42, 0.085),
		Vector2.new(0.5, 0)
	)
	toast.Visible = false
	UiKit.responsive(toast)

	local label = UiKit.label(
		toast,
		"Message",
		"",
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		UiKit.Palette.Text,
		Enum.Font.Gotham,
		16
	)
	label.TextWrapped = true

	local generation = 0
	NetClient.On("Notify", function(payload: any)
		if type(payload) ~= "table" or type(payload.text) ~= "string" then
			return
		end
		generation += 1
		local current = generation
		local kind = if type(payload.kind) == "string" then payload.kind else "info"
		toast.BackgroundColor3 = COLORS[kind] or UiKit.Palette.Panel
		label.Text = string.sub(payload.text, 1, 120)
		toast.Position = UDim2.fromScale(0.5, 0.09)
		toast.Visible = true
		TweenService:Create(toast, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
			Position = UDim2.fromScale(0.5, 0.12),
		}):Play()
		task.delay(3.5, function()
			if current ~= generation or toast.Parent == nil then
				return
			end
			toast.Visible = false
		end)
	end)

	return gui
end

return NotifyController
