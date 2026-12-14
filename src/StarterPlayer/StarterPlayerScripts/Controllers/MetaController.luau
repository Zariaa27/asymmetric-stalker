--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)
local UiKit = require(script.Parent.UiKit)

local MetaController = {}

local Palette = UiKit.Palette

local function panel(
	parent: Instance,
	name: string,
	title: string,
	accent: Color3
): { Frame: Frame, Title: TextLabel }
	local frame = UiKit.panel(
		parent,
		name,
		UDim2.fromScale(0.54, 0.5),
		UDim2.fromScale(0.70, 0.74),
		Vector2.new(0.5, 0.5)
	)
	frame.Visible = false

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromScale(0.04, 0.035)
	header.Size = UDim2.fromScale(0.92, 0.105)
	header.BackgroundColor3 = accent
	header.BorderSizePixel = 0
	header.Parent = frame
	UiKit.corner(header, UDim.new(0, 10))
	UiKit.gradient(
		header,
		accent:Lerp(Color3.new(1, 1, 1), 0.12),
		accent:Lerp(Palette.Panel, 0.35),
		0
	)

	local heading = UiKit.label(
		header,
		"Title",
		title,
		UDim2.fromScale(0.04, 0.08),
		UDim2.fromScale(0.92, 0.84),
		Palette.Background
	)
	return { Frame = frame, Title = heading }
end

local function button(
	parent: Instance,
	name: string,
	position: UDim2,
	text: string,
	color: Color3?
): TextButton
	return UiKit.button(
		parent,
		name,
		text,
		position,
		UDim2.fromScale(0.84, 0.105),
		color or Palette.PanelRaised
	)
end

local function input(parent: Instance, name: string, position: UDim2, placeholder: string): TextBox
	local result = Instance.new("TextBox")
	result.Name = name
	result.Position = position
	result.Size = UDim2.fromScale(0.84, 0.105)
	result.BackgroundColor3 = Color3.fromRGB(30, 26, 38)
	result.TextColor3 = Palette.Text
	result.PlaceholderText = placeholder
	result.PlaceholderColor3 = Palette.Muted
	result.Text = ""
	result.TextScaled = true
	result.ClearTextOnFocus = false
	result.Font = Enum.Font.Gotham
	result.BorderSizePixel = 0
	result.Parent = parent
	UiKit.maxText(result, 18)
	UiKit.corner(result, UDim.new(0, 10))
	UiKit.stroke(result, Color3.fromRGB(92, 78, 108), 1, 0.4)
	return result
end

local function closeButton(frame: Frame, name: string, position: UDim2?): TextButton
	local close =
		button(frame, name, position or UDim2.fromScale(0.08, 0.82), "Close", Palette.Danger)
	close.Activated:Connect(function()
		frame.Visible = false
	end)
	return close
end

function MetaController.new(playerGuiOverride: Instance?)
	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerMeta")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerMeta"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local shop = panel(gui, "Shop", "Shop / Catalog", Palette.Accent)
	local crateButton = button(
		shop.Frame,
		"Crate300",
		UDim2.fromScale(0.08, 0.20),
		"◆  Standard Crate — 300 Coins",
		Palette.Accent
	)
	local trailButton = button(
		shop.Frame,
		"BasicTrail",
		UDim2.fromScale(0.08, 0.34),
		"✦  Basic Trail — 150 Coins",
		Palette.Violet
	)
	local shopStatus =
		button(shop.Frame, "ShopStatus", UDim2.fromScale(0.08, 0.48), "Cosmetic items only")
	shopStatus.Active = false
	closeButton(shop.Frame, "CloseShop")

	local quests = panel(gui, "Quests", "Daily / Weekly Quests", Palette.Teal)
	local surviveClaim = button(
		quests.Frame,
		"ClaimSurvive",
		UDim2.fromScale(0.08, 0.20),
		"✓  Claim: Survive 2 Rounds",
		Palette.Teal
	)
	local stunClaim = button(
		quests.Frame,
		"ClaimStun",
		UDim2.fromScale(0.08, 0.34),
		"✓  Claim: Stun Hunter Twice",
		Palette.Teal
	)
	local hunterClaim = button(
		quests.Frame,
		"ClaimHunter",
		UDim2.fromScale(0.08, 0.48),
		"✓  Claim: Win as Hunter",
		Palette.Teal
	)
	local rerollButton = button(
		quests.Frame,
		"Reroll",
		UDim2.fromScale(0.08, 0.62),
		"↻  Reroll one daily quest",
		Palette.Violet
	)
	closeButton(quests.Frame, "CloseQuests")

	local battlePass = panel(gui, "BattlePass", "Battle Pass — 50 Tiers", Palette.Violet)
	local battlePassStatus = button(
		battlePass.Frame,
		"TierView",
		UDim2.fromScale(0.08, 0.20),
		"★  Free Track / Premium Track",
		Palette.PanelRaised
	)
	battlePassStatus.Active = false
	closeButton(battlePass.Frame, "CloseBattlePass")

	local onboarding = panel(gui, "Onboarding", "Welcome to AsymmetricStalker", Palette.Gold)
	button(
		onboarding.Frame,
		"StepRole",
		UDim2.fromScale(0.08, 0.20),
		"1.  Hiders survive; Hunters eliminate",
		Palette.PanelRaised
	)
	button(
		onboarding.Frame,
		"StepMap",
		UDim2.fromScale(0.08, 0.34),
		"2.  Explore and vote for a map",
		Palette.PanelRaised
	)
	button(
		onboarding.Frame,
		"StepMobile",
		UDim2.fromScale(0.08, 0.48),
		"3.  Move, sprint, and use large touch buttons",
		Palette.PanelRaised
	)
	local completeTutorial = button(
		onboarding.Frame,
		"CloseOnboarding",
		UDim2.fromScale(0.08, 0.82),
		"Start Playing",
		Palette.Teal
	)

	local leaderboard = panel(gui, "Leaderboard", "Weekly Leaderboard", Palette.Blue)
	local closeLeaderboard = UiKit.button(
		leaderboard.Frame,
		"CloseLeaderboard",
		"×",
		UDim2.fromScale(0.95, 0.045),
		UDim2.fromOffset(56, 56),
		Palette.Danger,
		Palette.Text,
		16
	)
	closeLeaderboard.AnchorPoint = Vector2.new(1, 0)
	closeLeaderboard.Activated:Connect(function()
		leaderboard.Frame.Visible = false
	end)
	local leaderboardRows = Instance.new("TextLabel")
	leaderboardRows.Name = "Rows"
	leaderboardRows.Position = UDim2.fromScale(0.08, 0.20)
	leaderboardRows.Size = UDim2.fromScale(0.84, 0.52)
	leaderboardRows.BackgroundColor3 = Color3.fromRGB(24, 22, 32)
	leaderboardRows.BackgroundTransparency = 0.2
	leaderboardRows.Text = "Request leaderboard to load"
	leaderboardRows.TextWrapped = true
	leaderboardRows.TextScaled = true
	leaderboardRows.TextColor3 = Palette.Text
	leaderboardRows.Font = Enum.Font.Gotham
	leaderboardRows.Parent = leaderboard.Frame
	UiKit.maxText(leaderboardRows, 16)
	UiKit.corner(leaderboardRows, UDim.new(0, 10))
	UiKit.padding(leaderboardRows, 10)
	local requestLeaderboard = button(
		leaderboard.Frame,
		"RequestLeaderboard",
		UDim2.fromScale(0.08, 0.80),
		"↻  Refresh",
		Palette.Blue
	)

	local report = panel(gui, "Report", "Report a Player", Palette.Danger)
	local targetId =
		input(report.Frame, "TargetUserId", UDim2.fromScale(0.08, 0.20), "Target user id")
	local reason = input(report.Frame, "Reason", UDim2.fromScale(0.08, 0.34), "Reason (3-32 chars)")
	local submitReport = button(
		report.Frame,
		"SubmitReport",
		UDim2.fromScale(0.08, 0.52),
		"!  Submit report",
		Palette.Danger
	)
	closeButton(report.Frame, "CloseReport")

	local panels = {
		shop.Frame,
		quests.Frame,
		battlePass.Frame,
		onboarding.Frame,
		leaderboard.Frame,
		report.Frame,
	}
	for _, frame in panels do
		UiKit.responsive(frame, nil, nil, UDim2.fromScale(0.9, 0.86))
	end
	local nav = Instance.new("Frame")
	nav.Name = "MetaNav"
	nav.AnchorPoint = Vector2.new(0, 0.5)
	nav.Position = UDim2.fromScale(0.018, 0.52)
	nav.Size = UDim2.fromScale(0.095, 0.68)
	nav.BackgroundTransparency = 1
	nav.Parent = gui
	UiKit.responsive(nav, nil, nil, UDim2.fromScale(0.15, 0.68))

	local navEntries = {
		{ Name = "Shop", Glyph = "◆", Color = Palette.Accent, Frame = shop.Frame },
		{ Name = "Quests", Glyph = "✓", Color = Palette.Teal, Frame = quests.Frame },
		{ Name = "Pass", Glyph = "★", Color = Palette.Violet, Frame = battlePass.Frame },
		{ Name = "Board", Glyph = "▲", Color = Palette.Blue, Frame = leaderboard.Frame },
		{ Name = "Report", Glyph = "!", Color = Palette.Danger, Frame = report.Frame },
	}
	for index, entry in navEntries do
		local navButton = UiKit.button(
			nav,
			entry.Name,
			`{entry.Glyph}\n{entry.Name}`,
			UDim2.fromScale(0, (index - 1) * 0.195),
			UDim2.fromScale(1, 0.175),
			entry.Color
		)
		UiKit.setCorner(navButton, UDim.new(0, 14))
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
