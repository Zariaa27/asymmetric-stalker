--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local TensionController = {}

local tier = 0
local started = false
local edges: { Frame } = {}

local function edge(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	rotation: number
): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = Color3.fromRGB(136, 12, 24)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = parent

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Color = ColorSequence.new(Color3.fromRGB(156, 16, 30), Color3.fromRGB(84, 4, 14))
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = frame
	return frame
end

local function applyTier()
	local transparency = 1 - tier * 0.17
	if tier <= 0 then
		transparency = 1
	end
	for _, frame in edges do
		TweenService:Create(frame, TweenInfo.new(0.45, Enum.EasingStyle.Quad), {
			BackgroundTransparency = transparency,
		}):Play()
	end
end

function TensionController.Start(playerGuiOverride: Instance?)
	if started then
		return
	end
	started = true

	local playerGui = playerGuiOverride or Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AsymmetricStalkerTension")
	if old ~= nil then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AsymmetricStalkerTension"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2
	gui.Parent = playerGui

	table.insert(edges, edge(gui, "TensionTop", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), 90))
	table.insert(
		edges,
		edge(gui, "TensionBottom", UDim2.fromScale(0, 0.8), UDim2.fromScale(1, 0.2), 270)
	)
	table.insert(
		edges,
		edge(gui, "TensionLeft", UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0)
	)
	table.insert(
		edges,
		edge(gui, "TensionRight", UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180)
	)

	NetClient.On("Hunt/Proximity", function(payload: any)
		if type(payload) ~= "table" or type(payload.tier) ~= "number" then
			return
		end
		tier = math.clamp(math.floor(payload.tier), 0, 3)
		applyTier()
	end)
	NetClient.On("Hunt/Noise", function(_payload: any)
		-- Audio and haptic hooks land here without receiving hunter coordinates.
	end)
end

function TensionController.GetTier(): number
	return tier
end

return TensionController
