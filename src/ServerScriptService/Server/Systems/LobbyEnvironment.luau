--!strict

local Lighting = game:GetService("Lighting")

local LobbyEnvironment = {}

local function clearEffects()
	for _, existing in Lighting:GetChildren() do
		if existing:GetAttribute("AsymmetricStalkerLobbyEffect") == true then
			existing:Destroy()
		end
	end
end

function LobbyEnvironment.Apply()
	clearEffects()

	-- LightingStyle is a place-level setting; runtime servers cannot write it.
	-- Realistic is configured in default.project.json; quality is prioritized here.
	-- PrioritizeLightingQuality and LightingStyle are place-level settings.
	-- Do not write them from runtime server scripts.
	Lighting.ClockTime = 18.2
	Lighting.Brightness = 2.25
	Lighting.Ambient = Color3.fromRGB(58, 68, 72)
	Lighting.OutdoorAmbient = Color3.fromRGB(106, 120, 128)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.35
	Lighting.ExposureCompensation = 0.04
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.42

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AsymmetricStalkerLobbyAtmosphere"
	atmosphere:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	atmosphere.Density = 0.12
	atmosphere.Offset = 0.25
	atmosphere.Haze = 0.8
	atmosphere.Glare = 0.02
	atmosphere.Decay = Color3.fromRGB(74, 88, 98)
	atmosphere.Color = Color3.fromRGB(198, 218, 228)
	atmosphere.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "AsymmetricStalkerLobbyGrade"
	colorCorrection:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	colorCorrection.Brightness = 0.01
	colorCorrection.Contrast = 0.08
	colorCorrection.Saturation = -0.02
	colorCorrection.TintColor = Color3.fromRGB(228, 238, 240)
	colorCorrection.Parent = Lighting

	local bloomEffect = Instance.new("BloomEffect")
	bloomEffect.Name = "AsymmetricStalkerLobbyBloom"
	bloomEffect:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	bloomEffect.Intensity = 0.32
	bloomEffect.Size = 24
	bloomEffect.Threshold = 1.1
	bloomEffect.Parent = Lighting

	-- Kept intentionally subtle; this is global environmental depth, not a
	-- per-frame camera effect or a gameplay visibility penalty.
	local depthOfField = Instance.new("DepthOfFieldEffect")
	depthOfField.Name = "AsymmetricStalkerLobbyDepthOfField"
	depthOfField:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	depthOfField.FocusDistance = 48
	depthOfField.InFocusRadius = 44
	depthOfField.NearIntensity = 0.005
	depthOfField.FarIntensity = 0.015
	depthOfField.Parent = Lighting
end

function LobbyEnvironment.Clear()
	clearEffects()
end

return LobbyEnvironment
