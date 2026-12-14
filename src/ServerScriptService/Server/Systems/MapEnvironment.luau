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

	local profile = definition.Lighting or {}
	local clockTime = if type(profile.ClockTime) == "number" then profile.ClockTime else 0.3
	local brightness = if type(profile.Brightness) == "number" then profile.Brightness else 1.6
	local ambient = rgb(profile.Ambient, Color3.fromRGB(44, 36, 40))
	local atmosphereColor =
		rgb(profile.AtmosphereColor, rgb(profile.Fog, Color3.fromRGB(18, 14, 16)))
	local decay = rgb(profile.Decay, ambient)
	local density = if type(profile.Density) == "number" then profile.Density else 0.34
	local offset = if type(profile.Offset) == "number" then profile.Offset else 0.1
	local haze = if type(profile.Haze) == "number" then profile.Haze else 1
	local glare = if type(profile.Glare) == "number" then profile.Glare else 0.03
	local bloom = if type(profile.Bloom) == "number" then profile.Bloom else 0.5

	Lighting.ClockTime = clockTime
	Lighting.Brightness = brightness
	Lighting.Ambient = ambient
	Lighting.OutdoorAmbient = Color3.new(
		math.clamp(ambient.R * 1.75 + 0.06, ambient.R, 1),
		math.clamp(ambient.G * 1.75 + 0.06, ambient.G, 1),
		math.clamp(ambient.B * 1.75 + 0.06, ambient.B, 1)
	)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.32
	Lighting.ExposureCompensation = 0.05
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AsymmetricStalkerMapAtmosphere"
	atmosphere:SetAttribute("AsymmetricStalkerMapEffect", true)
	atmosphere.Density = density
	atmosphere.Offset = offset
	atmosphere.Haze = haze
	atmosphere.Glare = glare
	atmosphere.Decay = decay
	atmosphere.Color = atmosphereColor
	atmosphere.Parent = Lighting

	local grade = profile.ColorGrade or {}
	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "AsymmetricStalkerMapGrade"
	colorCorrection:SetAttribute("AsymmetricStalkerMapEffect", true)
	colorCorrection.Brightness = if type(grade.Brightness) == "number"
		then grade.Brightness
		else 0.01
	colorCorrection.Contrast = if type(grade.Contrast) == "number" then grade.Contrast else 0.12
	colorCorrection.Saturation = if type(grade.Saturation) == "number"
		then grade.Saturation
		else 0.04
	colorCorrection.TintColor = rgb(grade.Tint, ambient)
	colorCorrection.Parent = Lighting

	local bloomEffect = Instance.new("BloomEffect")
	bloomEffect.Name = "AsymmetricStalkerMapBloom"
	bloomEffect:SetAttribute("AsymmetricStalkerMapEffect", true)
	bloomEffect.Intensity = bloom
	bloomEffect.Size = if type(profile.BloomSize) == "number" then profile.BloomSize else 24
	bloomEffect.Threshold = if type(profile.BloomThreshold) == "number"
		then profile.BloomThreshold
		else 1.05
	bloomEffect.Parent = Lighting

	local depthOfField = profile.DepthOfField or {}
	local depthEffect = Instance.new("DepthOfFieldEffect")
	depthEffect.Name = "AsymmetricStalkerMapDepthOfField"
	depthEffect:SetAttribute("AsymmetricStalkerMapEffect", true)
	depthEffect.FocusDistance = if type(depthOfField.FocusDistance) == "number"
		then depthOfField.FocusDistance
		else 48
	depthEffect.InFocusRadius = if type(depthOfField.InFocusRadius) == "number"
		then depthOfField.InFocusRadius
		else 44
	depthEffect.NearIntensity = if type(depthOfField.NearIntensity) == "number"
		then depthOfField.NearIntensity
		else 0.01
	depthEffect.FarIntensity = if type(depthOfField.FarIntensity) == "number"
		then depthOfField.FarIntensity
		else 0.025
	depthEffect.Parent = Lighting
end

function MapEnvironment.Clear()
	clearEffects()
end

return MapEnvironment
