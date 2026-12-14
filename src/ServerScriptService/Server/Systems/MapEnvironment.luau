--!strict

local Lighting = game:GetService("Lighting")

local MapEnvironment = {}

function MapEnvironment.Apply(definition: any)
	for _, existing in Lighting:GetChildren() do
		if existing:GetAttribute("AsymmetricStalkerMapEffect") == true then
			existing:Destroy()
		end
	end

	local palette = definition.Palette
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AsymmetricStalkerMapAtmosphere"
	atmosphere:SetAttribute("AsymmetricStalkerMapEffect", true)
	atmosphere.Density = 0.28
	atmosphere.Haze = 1.8
	atmosphere.Glare = 0.05
	atmosphere.Decay = Color3.fromRGB(palette.Wall.R, palette.Wall.G, palette.Wall.B)
	atmosphere.Color = Color3.fromRGB(palette.Accent.R, palette.Accent.G, palette.Accent.B)
	atmosphere.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "AsymmetricStalkerMapGrade"
	colorCorrection:SetAttribute("AsymmetricStalkerMapEffect", true)
	colorCorrection.Brightness = -0.04
	colorCorrection.Contrast = 0.08
	colorCorrection.Saturation = -0.08
	colorCorrection.TintColor = Color3.fromRGB(palette.Wall.R, palette.Wall.G, palette.Wall.B)
	colorCorrection.Parent = Lighting

	Lighting.ClockTime = 0.6
end

function MapEnvironment.Clear()
	for _, existing in Lighting:GetChildren() do
		if existing:GetAttribute("AsymmetricStalkerMapEffect") == true then
			existing:Destroy()
		end
	end
end

return MapEnvironment
