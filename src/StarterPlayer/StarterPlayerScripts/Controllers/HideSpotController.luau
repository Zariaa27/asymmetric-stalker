--!strict

-- Adds a clear leave affordance while the player is anchored inside a hiding
-- spot. The world ProximityPrompt remains usable for keyboard/gamepad; this
-- button is a touch-friendly equivalent sent as an intent to the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local HideSpotController = {}

function HideSpotController.new(playerGuiOverride: Instance?)
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerHide")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerHide"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Parent = playerGui

	local card = UiKit.panel(
		gui,
		"HiddenCard",
		UDim2.fromScale(0.5, 0.78),
		UDim2.fromScale(0.42, 0.14),
		Vector2.new(0.5, 0.5)
	)
	card.Visible = false
	UiKit.responsive(card)

	local text = UiKit.label(
		card,
		"Status",
		"HIDDEN",
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.36),
		UiKit.Palette.Teal,
		nil,
		16
	)
	local leave = UiKit.button(
		card,
		"Leave",
		"LEAVE HIDING SPOT",
		UDim2.fromScale(0.06, 0.52),
		UDim2.fromScale(0.88, 0.38),
		UiKit.Palette.Danger,
		UiKit.Palette.Text,
		16
	)

	local latestKind = ""
	local function render(hidden: boolean, kind: string)
		card.Visible = hidden
		latestKind = kind
		text.Text = if hidden and kind ~= "" then `HIDDEN · {string.upper(kind)}` else "HIDDEN"
	end

	leave.Activated:Connect(function()
		if card.Visible then
			NetClient.Fire("Hide/Leave", {})
		end
	end)

	NetClient.On("Hide/State", function(payload: any)
		if type(payload) ~= "table" or type(payload.hidden) ~= "boolean" then
			return
		end
		local kind = if type(payload.kind) == "string" then payload.kind else latestKind
		render(payload.hidden, kind)
	end)

	return gui
end

return HideSpotController
