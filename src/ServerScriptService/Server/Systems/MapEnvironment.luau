--!strict

local Lighting = game:GetService("Lighting")

local MapEnvironment = {}

local function rgb(value: any, fallback: Color3): Color3
	if type(value) ~= "table" or type(value.R) ~= "number" then
		return fallback
	end
	return Color3.fromRGB(value.R, value.G, value.B)
end

local function clearEffects()
	for _, existing in Lighting:GetChildren() do
		if existing:GetAttribute("AsymmetricStalkerMapEffect") == true then
			existing:Destroy()
		end
	end
end

function MapEnvironment.Apply(definition: any)
	clearEffects()

	local palette = definition.Palette
	local profile = definition.Lighting or {}
	local clockTime = if type(profile.ClockTime) == "number" then profile.ClockTime else 0.3
	local brightness = if type(profile.Brightness) == "number" then profile.Brightness else 1.6
	local ambient = rgb(profile.Ambient, Color3.fromRGB(44, 36, 40))
	local fog = rgb(profile.Fog, Color3.fromRGB(18, 14, 16))
	local fogEnd = if type(profile.FogEnd) == "number" then profile.FogEnd else 130
	local density = if type(profile.Density) == "number" then profile.Density else 0.34
	local bloom = if type(profile.Bloom) == "number" then profile.Bloom else 0.5

	Lighting.ClockTime = clockTime
	Lighting.Brightness = brightness
	Lighting.Ambient = ambient
	Lighting.OutdoorAmbient = Color3.new(
		math.min(1, ambient.R * 2.1 + 0.08),
		math.min(1, ambient.G * 2.1 + 0.08),
		math.min(1, ambient.B * 2.1 + 0.08)
	)
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.ExposureCompensation = 0.12
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.FogColor = fog
	Lighting.FogStart = 0
	Lighting.FogEnd = fogEnd

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AsymmetricStalkerMapAtmosphere"
	atmosphere:SetAttribute("AsymmetricStalkerMapEffect", true)
	atmosphere.Density = density
	atmosphere.Haze = 1.5 + density
	atmosphere.Glare = 0.05
	atmosphere.Decay = Color3.fromRGB(palette.Wall.R, palette.Wall.G, palette.Wall.B)
	atmosphere.Color = Color3.fromRGB(palette.Accent.R, palette.Accent.G, palette.Accent.B)
	atmosphere.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "AsymmetricStalkerMapGrade"
	colorCorrection:SetAttribute("AsymmetricStalkerMapEffect", true)
	colorCorrection.Brightness = 0.02
	colorCorrection.Contrast = 0.12
	colorCorrection.Saturation = 0.04
	colorCorrection.TintColor = Color3.fromRGB(palette.Wall.R, palette.Wall.G, palette.Wall.B)
	colorCorrection.Parent = Lighting

	local bloomEffect = Instance.new("BloomEffect")
	bloomEffect.Name = "AsymmetricStalkerMapBloom"
	bloomEffect:SetAttribute("AsymmetricStalkerMapEffect", true)
	bloomEffect.Intensity = bloom
	bloomEffect.Size = 28
	bloomEffect.Threshold = 1.05
	bloomEffect.Parent = Lighting
end

function MapEnvironment.Clear()
	clearEffects()
end

return MapEnvironment
