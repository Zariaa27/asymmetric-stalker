--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local MetaController = {}

local function panel(
	parent: Instance,
	name: string,
	title: string
): { Frame: Frame, Title: TextLabel }
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.52)
	frame.Size = UDim2.fromScale(0.78, 0.72)
	frame.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	frame.BackgroundTransparency = 0.05
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = parent

	local heading = Instance.new("TextLabel")
	heading.Name = "Title"
	heading.Position = UDim2.fromScale(0.05, 0.04)
	heading.Size = UDim2.fromScale(0.90, 0.10)
	heading.BackgroundTransparency = 1
	heading.Text = title
	heading.TextColor3 = Color3.new(1, 1, 1)
	heading.TextScaled = true
	heading.Font = Enum.Font.GothamBold
	heading.Parent = frame
	return { Frame = frame, Title = heading }
end

local function button(parent: Instance, name: string, position: UDim2, text: string): TextButton
	local result = Instance.new("TextButton")
	result.Name = name
	result.Position = position
	result.Size = UDim2.fromScale(0.84, 0.12)
	result.BackgroundColor3 = Color3.fromRGB(52, 52, 62)
	result.Text = text
	result.TextScaled = true
	result.Font = Enum.Font.GothamBold
	result.TextColor3 = Color3.new(1, 1, 1)
	result.Parent = parent
	return result
end

function MetaController.new()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerMeta")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerMeta"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local shop = panel(gui, "Shop", "Shop / Catalog")
	button(shop.Frame, "Crate300", UDim2.fromScale(0.08, 0.20), "Standard Crate - 300 Coins")
	button(shop.Frame, "Key3", UDim2.fromScale(0.08, 0.36), "3 Keys - 99 R$")
	button(shop.Frame, "CloseShop", UDim2.fromScale(0.08, 0.78), "Close")

	local quests = panel(gui, "Quests", "Daily / Weekly Quests")
	button(quests.Frame, "ClaimSurvive", UDim2.fromScale(0.08, 0.20), "Claim: Survive 2 Rounds")
	button(quests.Frame, "ClaimStun", UDim2.fromScale(0.08, 0.36), "Claim: Stun Hunter Twice")
	button(quests.Frame, "ClaimHunter", UDim2.fromScale(0.08, 0.52), "Claim: Win as Hunter")
	button(quests.Frame, "CloseQuests", UDim2.fromScale(0.08, 0.78), "Close")

	local battlePass = panel(gui, "BattlePass", "Battle Pass - 50 Tiers")
	button(battlePass.Frame, "TierView", UDim2.fromScale(0.08, 0.20), "Free Track / Premium Track")
	button(battlePass.Frame, "CloseBattlePass", UDim2.fromScale(0.08, 0.78), "Close")

	local onboarding = panel(gui, "Onboarding", "Welcome to AsymmetricStalker")
	button(
		onboarding.Frame,
		"StepRole",
		UDim2.fromScale(0.08, 0.20),
		"1. Hiders survive; Hunters eliminate"
	)
	button(
		onboarding.Frame,
		"StepMap",
		UDim2.fromScale(0.08, 0.36),
		"2. Explore and vote for a map"
	)
	button(
		onboarding.Frame,
		"StepMobile",
		UDim2.fromScale(0.08, 0.52),
		"3. Move, sprint, and use the large touch buttons"
	)
	button(onboarding.Frame, "CloseOnboarding", UDim2.fromScale(0.08, 0.78), "Start Playing")

	local nav = Instance.new("Frame")
	nav.Name = "MetaNav"
	nav.AnchorPoint = Vector2.new(0, 1)
	nav.Position = UDim2.fromScale(0.02, 0.99)
	nav.Size = UDim2.fromScale(0.42, 0.10)
	nav.BackgroundTransparency = 1
	nav.Parent = gui

	for index, entry in
		{ { "Shop", shop.Frame }, { "Quests", quests.Frame }, { "Pass", battlePass.Frame } }
	do
		local b = Instance.new("TextButton")
		b.Name = entry[1] :: string
		b.Position = UDim2.fromScale((index - 1) * 0.32, 0)
		b.Size = UDim2.fromScale(0.30, 1)
		b.Text = entry[1] :: string
		b.TextScaled = true
		b.Font = Enum.Font.GothamBold
		b.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = nav
		b.Activated:Connect(function()
			shop.Frame.Visible = false
			quests.Frame.Visible = false
			battlePass.Frame.Visible = false
			(entry[2] :: Frame).Visible = true
		end)
	end

	for _, closeName in { "CloseShop", "CloseQuests", "CloseBattlePass", "CloseOnboarding" } do
		local close = gui:FindFirstChild(closeName, true)
		if close ~= nil and close:IsA("TextButton") then
			close.Activated:Connect(function()
				shop.Frame.Visible = false
				quests.Frame.Visible = false
				battlePass.Frame.Visible = false
				onboarding.Frame.Visible = false
			end)
		end
	end

	NetClient.On("Profile/Sync", function(payload: any)
		if type(payload) == "table" and type(payload.data) == "table" then
			if
				type(payload.data.Flags) == "table"
				and payload.data.Flags.TutorialComplete ~= true
			then
				onboarding.Frame.Visible = true
			end
		end
	end)

	return gui
end

return MetaController
