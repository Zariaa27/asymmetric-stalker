--!strict

local MapConfig = require("../../ReplicatedStorage/Shared/Config/MapConfig")

export type Point3 = { X: number, Y: number, Z: number }
export type Bounds = {
	Min: Point3,
	Max: Point3,
	SafeSamples: { Point3 }?,
}
export type Rgb = { R: number, G: number, B: number }
export type ColorGradeProfile = {
	Brightness: number,
	Contrast: number,
	Saturation: number,
	Tint: Rgb,
}
export type DepthOfFieldProfile = {
	FocusDistance: number,
	InFocusRadius: number,
	NearIntensity: number,
	FarIntensity: number,
}
export type LightingMood = {
	Offset: number?,
	Haze: number?,
	Glare: number?,
	AtmosphereColor: Rgb?,
	Decay: Rgb?,
	GradeContrast: number?,
	GradeSaturation: number?,
	GradeTint: Rgb?,
	BloomSize: number?,
	BloomThreshold: number?,
}
export type LightingProfile = {
	ClockTime: number,
	Brightness: number,
	Ambient: Rgb,
	Fog: Rgb,
	FogEnd: number,
	Density: number,
	Offset: number,
	Haze: number,
	Glare: number,
	AtmosphereColor: Rgb,
	Decay: Rgb,
	Bloom: number,
	BloomSize: number,
	BloomThreshold: number,
	ColorGrade: ColorGradeProfile,
	DepthOfField: DepthOfFieldProfile,
}
export type MapDef = {
	Id: string,
	DisplayName: string,
	Theme: string,
	MaxPlayers: number,
	ZoneStages: number,
	Bounds: Bounds,
	SpawnPoints: { Point3 },
	HunterSpawn: Point3,
	Palette: { [string]: Rgb },
	Lighting: LightingProfile,
}

local commonBounds: Bounds = {
	Min = { X = -50, Y = -8, Z = -50 },
	Max = { X = 50, Y = 30, Z = 50 },
	SafeSamples = {
		{ X = 0, Y = 2, Z = 0 },
		{ X = -18, Y = 2, Z = -18 },
		{ X = 18, Y = 2, Z = 18 },
		{ X = -18, Y = 2, Z = 18 },
		{ X = 18, Y = 2, Z = -18 },
	},
}

local function point(x: number, y: number, z: number): Point3
	return { X = x, Y = y, Z = z }
end

local function spawnRing(): { Point3 }
	local points: { Point3 } = {}
	for index = 1, 12 do
		local angle = (index - 1) / 12 * math.pi * 2
		points[index] = point(math.cos(angle) * 14, 2, math.sin(angle) * 14)
	end
	return table.freeze(points) :: { Point3 }
end

local function color(r: number, g: number, b: number): Rgb
	return table.freeze({ R = r, G = g, B = b }) :: Rgb
end

local function lighting(
	clockTime: number,
	brightness: number,
	ambient: Rgb,
	fog: Rgb,
	fogEnd: number,
	density: number,
	bloom: number,
	mood: LightingMood?
): LightingProfile
	local gradeTint = if mood ~= nil and mood.GradeTint ~= nil then mood.GradeTint else ambient
	return table.freeze({
		ClockTime = clockTime,
		Brightness = brightness,
		Ambient = ambient,
		Fog = fog,
		FogEnd = fogEnd,
		Density = density,
		Offset = if mood ~= nil and mood.Offset ~= nil then mood.Offset else 0.25,
		Haze = if mood ~= nil and mood.Haze ~= nil
			then mood.Haze
			else math.clamp(density * 3.2, 0.4, 1.8),
		Glare = if mood ~= nil and mood.Glare ~= nil
			then mood.Glare
			else math.clamp(bloom * 0.04, 0, 0.08),
		AtmosphereColor = if mood ~= nil and mood.AtmosphereColor ~= nil
			then mood.AtmosphereColor
			else fog,
		Decay = if mood ~= nil and mood.Decay ~= nil then mood.Decay else ambient,
		Bloom = bloom,
		BloomSize = if mood ~= nil and mood.BloomSize ~= nil then mood.BloomSize else 24,
		BloomThreshold = if mood ~= nil and mood.BloomThreshold ~= nil
			then mood.BloomThreshold
			else 1.05,
		ColorGrade = table.freeze({
			Brightness = 0.01,
			Contrast = if mood ~= nil and mood.GradeContrast ~= nil
				then mood.GradeContrast
				else 0.12,
			Saturation = if mood ~= nil and mood.GradeSaturation ~= nil
				then mood.GradeSaturation
				else 0.04,
			Tint = gradeTint,
		}) :: ColorGradeProfile,
		DepthOfField = table.freeze({
			FocusDistance = 48,
			InFocusRadius = 44,
			NearIntensity = 0.01,
			FarIntensity = 0.025,
		}) :: DepthOfFieldProfile,
	}) :: LightingProfile
end

local function definition(
	id: string,
	displayName: string,
	theme: string,
	palette: { [string]: Rgb },
	profile: LightingProfile
): MapDef
	return table.freeze({
		Id = id,
		DisplayName = displayName,
		Theme = theme,
		MaxPlayers = MapConfig.MaxPlayers,
		ZoneStages = MapConfig.ZoneStages,
		Bounds = commonBounds,
		SpawnPoints = spawnRing(),
		HunterSpawn = point(
			MapConfig.HunterSpawnOffset.X,
			MapConfig.HunterSpawnOffset.Y,
			MapConfig.HunterSpawnOffset.Z
		),
		Palette = table.freeze(palette),
		Lighting = profile,
	}) :: MapDef
end

local catalog: { [string]: MapDef } = {
	BlackwoodManor = definition(
		"BlackwoodManor",
		"Blackwood Manor",
		"Victorian manor",
		{
			Floor = color(43, 38, 36),
			Wall = color(78, 68, 62),
			Accent = color(196, 92, 58),
		},
		lighting(0.35, 1.5, color(44, 33, 35), color(18, 13, 15), 140, 0.34, 0.55, {
			Offset = 0.28,
			Haze = 1.1,
			Glare = 0.02,
			AtmosphereColor = color(50, 38, 34),
			Decay = color(24, 16, 16),
			GradeContrast = 0.17,
			GradeSaturation = 0.07,
			GradeTint = color(234, 216, 190),
			BloomSize = 26,
		})
	),
	AbandonedAsylum = definition(
		"AbandonedAsylum",
		"Abandoned Asylum",
		"Medical horror",
		{
			Floor = color(72, 76, 70),
			Wall = color(142, 145, 136),
			Accent = color(120, 178, 150),
		},
		lighting(1.0, 1.9, color(54, 60, 56), color(24, 30, 28), 130, 0.3, 0.45, {
			Offset = 0.32,
			Haze = 1.35,
			Glare = 0.01,
			AtmosphereColor = color(58, 72, 65),
			Decay = color(19, 26, 22),
			GradeContrast = 0.17,
			GradeSaturation = -0.08,
			GradeTint = color(212, 228, 218),
			BloomThreshold = 1.2,
		})
	),
	FloodedCatacombs = definition(
		"FloodedCatacombs",
		"Flooded Catacombs",
		"Underground tomb",
		{
			Floor = color(38, 48, 46),
			Wall = color(70, 82, 78),
			Accent = color(64, 150, 158),
		},
		lighting(0.2, 1.2, color(32, 44, 42), color(12, 20, 20), 100, 0.44, 0.4, {
			Offset = 0.42,
			Haze = 2.2,
			Glare = 0,
			AtmosphereColor = color(18, 44, 46),
			Decay = color(7, 13, 16),
			GradeContrast = 0.2,
			GradeSaturation = -0.1,
			GradeTint = color(172, 216, 212),
			BloomSize = 20,
			BloomThreshold = 1.2,
		})
	),
	FogwoodCamp = definition(
		"FogwoodCamp",
		"Fogwood Camp",
		"Cursed woodland",
		{
			Floor = color(42, 55, 37),
			Wall = color(61, 72, 52),
			Accent = color(224, 152, 72),
		},
		lighting(0.25, 1.3, color(38, 46, 30), color(18, 24, 16), 120, 0.38, 0.4, {
			Offset = 0.5,
			Haze = 2.4,
			Glare = 0.02,
			AtmosphereColor = color(28, 42, 24),
			Decay = color(10, 18, 10),
			GradeContrast = 0.16,
			GradeSaturation = -0.05,
			GradeTint = color(212, 224, 184),
			BloomSize = 20,
		})
	),
	SilentObservatory = definition(
		"SilentObservatory",
		"Silent Observatory",
		"Cosmic isolation",
		{
			Floor = color(36, 41, 52),
			Wall = color(69, 76, 92),
			Accent = color(128, 104, 214),
		},
		lighting(0.1, 1.4, color(34, 38, 58), color(14, 16, 30), 130, 0.3, 0.6, {
			Offset = 0.22,
			Haze = 1.25,
			Glare = 0.06,
			AtmosphereColor = color(42, 48, 82),
			Decay = color(14, 16, 28),
			GradeContrast = 0.2,
			GradeSaturation = -0.08,
			GradeTint = color(206, 210, 242),
			BloomSize = 28,
			BloomThreshold = 1.1,
		})
	),
	DrownedCarnival = definition(
		"DrownedCarnival",
		"Drowned Carnival",
		"Flooded fairground",
		{
			Floor = color(58, 52, 48),
			Wall = color(116, 83, 70),
			Accent = color(232, 96, 126),
		},
		lighting(0.3, 1.4, color(48, 36, 30), color(26, 18, 20), 115, 0.4, 0.55, {
			Offset = 0.34,
			Haze = 2.0,
			Glare = 0.02,
			AtmosphereColor = color(54, 38, 48),
			Decay = color(19, 12, 17),
			GradeContrast = 0.18,
			GradeSaturation = -0.12,
			GradeTint = color(224, 196, 204),
			BloomSize = 24,
			BloomThreshold = 1.25,
		})
	),
	AshenChapel = definition(
		"AshenChapel",
		"Ashen Chapel",
		"Ruined sanctuary",
		{
			Floor = color(61, 58, 55),
			Wall = color(92, 88, 82),
			Accent = color(238, 178, 92),
		},
		lighting(0.4, 1.5, color(44, 38, 32), color(22, 18, 16), 135, 0.32, 0.5, {
			Offset = 0.27,
			Haze = 1.05,
			Glare = 0.04,
			AtmosphereColor = color(54, 42, 30),
			Decay = color(19, 13, 11),
			GradeContrast = 0.2,
			GradeSaturation = -0.06,
			GradeTint = color(232, 206, 170),
			BloomSize = 26,
		})
	),
	UndergroundStation = definition(
		"UndergroundStation",
		"The Underground Station",
		"Subway horror",
		{
			Floor = color(42, 44, 43),
			Wall = color(73, 78, 75),
			Accent = color(244, 196, 72),
		},
		lighting(0.8, 1.8, color(44, 48, 44), color(20, 22, 22), 105, 0.36, 0.45, {
			Offset = 0.38,
			Haze = 1.5,
			Glare = 0.01,
			AtmosphereColor = color(42, 56, 48),
			Decay = color(12, 17, 15),
			GradeContrast = 0.16,
			GradeSaturation = -0.07,
			GradeTint = color(206, 224, 208),
			BloomSize = 22,
			BloomThreshold = 1.2,
		})
	),
	RedForest = definition(
		"RedForest",
		"Red Forest",
		"Crimson woodland",
		{
			Floor = color(55, 36, 36),
			Wall = color(82, 48, 44),
			Accent = color(226, 70, 70),
		},
		lighting(0.3, 1.3, color(52, 30, 30), color(30, 14, 14), 125, 0.42, 0.5, {
			Offset = 0.38,
			Haze = 1.8,
			Glare = 0.04,
			AtmosphereColor = color(72, 36, 38),
			Decay = color(24, 10, 12),
			GradeContrast = 0.22,
			GradeSaturation = -0.08,
			GradeTint = color(238, 188, 188),
			BloomSize = 24,
		})
	),
	DeadMotel = definition(
		"DeadMotel",
		"Dead Motel",
		"Desert roadside",
		{
			Floor = color(92, 82, 66),
			Wall = color(128, 116, 96),
			Accent = color(255, 92, 156),
		},
		lighting(0.25, 1.5, color(55, 44, 32), color(28, 22, 18), 145, 0.3, 0.5, {
			Offset = 0.3,
			Haze = 1.15,
			Glare = 0.03,
			AtmosphereColor = color(92, 72, 58),
			Decay = color(35, 24, 20),
			GradeContrast = 0.14,
			GradeSaturation = -0.04,
			GradeTint = color(238, 214, 196),
			BloomSize = 22,
		})
	),
	SnowboundLaboratory = definition(
		"SnowboundLaboratory",
		"Snowbound Laboratory",
		"Polar research",
		{
			Floor = color(150, 158, 160),
			Wall = color(196, 202, 204),
			Accent = color(96, 206, 244),
		},
		lighting(0.6, 1.9, color(66, 78, 86), color(36, 44, 50), 110, 0.34, 0.5, {
			Offset = 0.36,
			Haze = 1.35,
			Glare = 0.02,
			AtmosphereColor = color(82, 104, 112),
			Decay = color(28, 38, 44),
			GradeContrast = 0.18,
			GradeSaturation = -0.09,
			GradeTint = color(204, 224, 226),
			BloomSize = 22,
			BloomThreshold = 1.15,
		})
	),
	HollowMines = definition(
		"HollowMines",
		"The Hollow Mines",
		"Dark excavation",
		{
			Floor = color(55, 48, 42),
			Wall = color(82, 72, 62),
			Accent = color(240, 168, 64),
		},
		lighting(0.15, 1.2, color(38, 30, 22), color(18, 14, 10), 95, 0.46, 0.4, {
			Offset = 0.44,
			Haze = 2.1,
			Glare = 0.04,
			AtmosphereColor = color(54, 42, 30),
			Decay = color(20, 14, 10),
			GradeContrast = 0.24,
			GradeSaturation = -0.11,
			GradeTint = color(226, 198, 158),
			BloomSize = 20,
			BloomThreshold = 1.25,
		})
	),
}

return table.freeze(catalog)
