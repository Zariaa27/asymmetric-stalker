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

	Lighting.ClockTime = 18.2
	Lighting.Brightness = 2.7
	Lighting.Ambient = Color3.fromRGB(88, 68, 58)
	Lighting.OutdoorAmbient = Color3.fromRGB(122, 96, 84)
	Lighting.EnvironmentDiffuseScale = 0.75
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ExposureCompensation = 0.18
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4
	Lighting.FogColor = Color3.fromRGB(58, 40, 34)
	Lighting.FogStart = 40
	Lighting.FogEnd = 420

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AsymmetricStalkerLobbyAtmosphere"
	atmosphere:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	atmosphere.Density = 0.18
	atmosphere.Haze = 1.1
	atmosphere.Glare = 0.08
	atmosphere.Decay = Color3.fromRGB(84, 58, 48)
	atmosphere.Color = Color3.fromRGB(255, 198, 148)
	atmosphere.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "AsymmetricStalkerLobbyGrade"
	colorCorrection:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	colorCorrection.Brightness = 0.03
	colorCorrection.Contrast = 0.08
	colorCorrection.Saturation = 0.06
	colorCorrection.TintColor = Color3.fromRGB(255, 228, 202)
	colorCorrection.Parent = Lighting

	local bloomEffect = Instance.new("BloomEffect")
	bloomEffect.Name = "AsymmetricStalkerLobbyBloom"
	bloomEffect:SetAttribute("AsymmetricStalkerLobbyEffect", true)
	bloomEffect.Intensity = 0.55
	bloomEffect.Size = 32
	bloomEffect.Threshold = 1
	bloomEffect.Parent = Lighting
end

function LobbyEnvironment.Clear()
	clearEffects()
end

return LobbyEnvironment
