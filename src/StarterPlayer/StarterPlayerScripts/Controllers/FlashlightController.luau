--!strict

-- Local flashlight presentation. The light is a camera-following SpotLight so the
-- beam aims where the player looks; it never changes server state or combat values.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local FlashlightController = {}

local enabled = false
local started = false
local available = false
local rig: Part? = nil
local light: SpotLight? = nil
local spill: PointLight? = nil
local updateConnection: RBXScriptConnection? = nil
local changedCallback: ((boolean) -> ())? = nil

local function ensureRig(): Part
	local existing = rig
	if existing ~= nil and existing.Parent ~= nil then
		return existing
	end

	local part = Instance.new("Part")
	part.Name = "AsymmetricStalkerFlashlightRig"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = Workspace

	local spot = Instance.new("SpotLight")
	spot.Name = "FlashlightBeam"
	spot.Face = Enum.NormalId.Front
	spot.Angle = 58
	spot.Range = 68
	spot.Brightness = 3.1
	spot.Color = Color3.fromRGB(255, 242, 214)
	spot.Shadows = false
	spot.Enabled = enabled
	spot.Parent = part

	local glow = Instance.new("PointLight")
	glow.Name = "FlashlightSpill"
	glow.Range = 14
	glow.Brightness = 0.55
	glow.Color = Color3.fromRGB(255, 238, 206)
	glow.Shadows = false
	glow.Enabled = enabled
	glow.Parent = part

	rig = part
	light = spot
	spill = glow

	if updateConnection == nil then
		updateConnection = RunService.RenderStepped:Connect(function()
			if not enabled then
				return
			end
			local camera = Workspace.CurrentCamera
			if camera == nil then
				return
			end
			ensureRig().CFrame = camera.CFrame
		end)
	end
	return part
end

local function applyState()
	local active = enabled and available
	local spot = light
	if spot ~= nil then
		spot.Enabled = active
	end
	local glow = spill
	if glow ~= nil then
		glow.Enabled = active
	end
	if active then
		ensureRig().CFrame = CFrame.new(0, -1000, 0)
	end
	if changedCallback ~= nil then
		changedCallback(active)
	end
end

function FlashlightController.SetChangedCallback(callback: ((boolean) -> ())?)
	changedCallback = callback
end

function FlashlightController.SetAvailable(value: boolean)
	available = value
	if not value then
		enabled = false
	end
	applyState()
end

function FlashlightController.IsAvailable(): boolean
	return available
end

function FlashlightController.IsEnabled(): boolean
	return enabled and available
end

function FlashlightController.SetEnabled(value: boolean)
	enabled = value
	applyState()
end

function FlashlightController.Toggle()
	if not available then
		return
	end
	enabled = not enabled
	applyState()
end

function FlashlightController.Start()
	if started then
		return
	end
	started = true

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			FlashlightController.Toggle()
		end
	end)

	NetClient.On("Round/State", function(payload: any)
		local inHunt = type(payload) == "table" and payload.State == "HuntPhase"
		FlashlightController.SetAvailable(inHunt)
	end)
end

return FlashlightController
