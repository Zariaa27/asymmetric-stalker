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

local function input(parent: Instance, name: string, position: UDim2, placeholder: string): TextBox
	local result = Instance.new("TextBox")
	result.Name = name
	result.Position = position
	result.Size = UDim2.fromScale(0.84, 0.12)
	result.BackgroundColor3 = Color3.fromRGB(38, 38, 46)
	result.TextColor3 = Color3.new(1, 1, 1)
	result.PlaceholderText = placeholder
	result.Text = ""
	result.TextScaled = true
	result.ClearTextOnFocus = false
	result.Font = Enum.Font.Gotham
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
	local crateButton =
		button(shop.Frame, "Crate300", UDim2.fromScale(0.08, 0.20), "Standard Crate - 300 Coins")
	local trailButton =
		button(shop.Frame, "BasicTrail", UDim2.fromScale(0.08, 0.36), "Basic Trail - 150 Coins")
	local shopStatus =
		button(shop.Frame, "ShopStatus", UDim2.fromScale(0.08, 0.52), "Cosmetic items only")
	shopStatus.Active = false
	button(shop.Frame, "CloseShop", UDim2.fromScale(0.08, 0.78), "Close")

	local quests = panel(gui, "Quests", "Daily / Weekly Quests")
	local surviveClaim =
		button(quests.Frame, "ClaimSurvive", UDim2.fromScale(0.08, 0.20), "Claim: Survive 2 Rounds")
	local stunClaim =
		button(quests.Frame, "ClaimStun", UDim2.fromScale(0.08, 0.36), "Claim: Stun Hunter Twice")
	local hunterClaim =
		button(quests.Frame, "ClaimHunter", UDim2.fromScale(0.08, 0.52), "Claim: Win as Hunter")
	local rerollButton =
		button(quests.Frame, "Reroll", UDim2.fromScale(0.08, 0.66), "Reroll one daily quest")
	button(quests.Frame, "CloseQuests", UDim2.fromScale(0.08, 0.82), "Close")

	local battlePass = panel(gui, "BattlePass", "Battle Pass - 50 Tiers")
	local battlePassStatus = button(
		battlePass.Frame,
		"TierView",
		UDim2.fromScale(0.08, 0.20),
		"Free Track / Premium Track"
	)
	battlePassStatus.Active = false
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
		"3. Move, sprint, and use large touch buttons"
	)
	local completeTutorial =
		button(onboarding.Frame, "CloseOnboarding", UDim2.fromScale(0.08, 0.78), "Start Playing")

	local leaderboard = panel(gui, "Leaderboard", "Weekly Leaderboard")
	local leaderboardRows = Instance.new("TextLabel")
	leaderboardRows.Name = "Rows"
	leaderboardRows.Position = UDim2.fromScale(0.08, 0.20)
	leaderboardRows.Size = UDim2.fromScale(0.84, 0.55)
	leaderboardRows.BackgroundTransparency = 1
	leaderboardRows.Text = "Request leaderboard to load"
	leaderboardRows.TextWrapped = true
	leaderboardRows.TextScaled = true
	leaderboardRows.TextColor3 = Color3.new(1, 1, 1)
	leaderboardRows.Parent = leaderboard.Frame
	local requestLeaderboard =
		button(leaderboard.Frame, "RequestLeaderboard", UDim2.fromScale(0.08, 0.78), "Refresh")

	local report = panel(gui, "Report", "Report a Player")
	local targetId =
		input(report.Frame, "TargetUserId", UDim2.fromScale(0.08, 0.20), "Target user id")
	local reason = input(report.Frame, "Reason", UDim2.fromScale(0.08, 0.36), "Reason (3-32 chars)")
	local submitReport =
		button(report.Frame, "SubmitReport", UDim2.fromScale(0.08, 0.54), "Submit report")
	button(report.Frame, "CloseReport", UDim2.fromScale(0.08, 0.78), "Close")

	local panels = {
		shop.Frame,
		quests.Frame,
		battlePass.Frame,
		onboarding.Frame,
		leaderboard.Frame,
		report.Frame,
	}
	local nav = Instance.new("Frame")
	nav.Name = "MetaNav"
	nav.AnchorPoint = Vector2.new(0, 1)
	nav.Position = UDim2.fromScale(0.02, 0.99)
	nav.Size = UDim2.fromScale(0.94, 0.10)
	nav.BackgroundTransparency = 1
	nav.Parent = gui

	local navEntries = {
		{ Name = "Shop", Frame = shop.Frame },
		{ Name = "Quests", Frame = quests.Frame },
		{ Name = "Pass", Frame = battlePass.Frame },
		{ Name = "Board", Frame = leaderboard.Frame },
		{ Name = "Report", Frame = report.Frame },
	}
	for index, entry in navEntries do
		local navButton = Instance.new("TextButton")
		navButton.Name = entry.Name
		navButton.Position = UDim2.fromScale((index - 1) * 0.195, 0)
		navButton.Size = UDim2.fromScale(0.185, 1)
		navButton.Text = entry.Name
		navButton.TextScaled = true
		navButton.Font = Enum.Font.GothamBold
		navButton.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
		navButton.TextColor3 = Color3.new(1, 1, 1)
		navButton.Parent = nav
		navButton.Activated:Connect(function()
			for _, frame in panels do
				frame.Visible = false
			end
			entry.Frame.Visible = true
		end)
	end

	crateButton.Activated:Connect(function()
		NetClient.Fire("Shop/Buy", { itemId = "StandardCrate", qty = 1 })
	end)
	trailButton.Activated:Connect(function()
		NetClient.Fire("Shop/Buy", { itemId = "BasicTrail", qty = 1 })
	end)
	surviveClaim.Activated:Connect(function()
		NetClient.Fire("Quest/Claim", { questId = "SurviveRounds" })
	end)
	stunClaim.Activated:Connect(function()
		NetClient.Fire("Quest/Claim", { questId = "StunHunter" })
	end)
	hunterClaim.Activated:Connect(function()
		NetClient.Fire("Quest/Claim", { questId = "WinHunter" })
	end)
	rerollButton.Activated:Connect(function()
		NetClient.Fire("Quest/Reroll", { questId = "SurviveRounds" })
	end)
	completeTutorial.Activated:Connect(function()
		NetClient.Fire("Onboarding/Complete", {})
		onboarding.Frame.Visible = false
	end)
	requestLeaderboard.Activated:Connect(function()
		NetClient.Fire("Leaderboard/Request", {})
	end)
	submitReport.Activated:Connect(function()
		local id = tonumber(targetId.Text)
		if id ~= nil and reason.Text ~= "" then
			NetClient.Fire(
				"Report/Submit",
				{ targetUserId = id, reason = string.sub(reason.Text, 1, 32) }
			)
		end
	end)

	NetClient.On("Leaderboard/Update", function(payload: any)
		if type(payload) ~= "table" or type(payload.entries) ~= "table" then
			return
		end
		local lines = {}
		for index, entry in payload.entries do
			if index > 10 then
				break
			end
			table.insert(lines, `{index}. {entry.Id} — {entry.Value}`)
		end
		leaderboardRows.Text = if #lines > 0 then table.concat(lines, "\n") else "No entries yet"
	end)
	NetClient.On("Profile/Sync", function(payload: any)
		local data = if type(payload) == "table" then payload.data else nil
		if type(data) ~= "table" then
			return
		end
		if type(data.Flags) == "table" and data.Flags.TutorialComplete ~= true then
			onboarding.Frame.Visible = true
		end
		if type(data.Progression) == "table" then
			battlePassStatus.Text = `Season Tier {data.Progression.SeasonTier or 1} / 50`
		end
	end)

	return gui
end

return MetaController
