--!strict

local MapConfig = require("../../ReplicatedStorage/Shared/Config/MapConfig")

export type Point3 = { X: number, Y: number, Z: number }
export type Bounds = {
	Min: Point3,
	Max: Point3,
	SafeSamples: { Point3 }?,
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
	Palette: { [string]: { R: number, G: number, B: number } },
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

local function color(r: number, g: number, b: number): { R: number, G: number, B: number }
	return table.freeze({ R = r, G = g, B = b }) :: { R: number, G: number, B: number }
end

local function definition(
	id: string,
	displayName: string,
	theme: string,
	palette: { [string]: { R: number, G: number, B: number } }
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
	}) :: MapDef
end

local catalog: { [string]: MapDef } = {
	BlackwoodManor = definition("BlackwoodManor", "Blackwood Manor", "Victorian manor", {
		Floor = color(43, 38, 36),
		Wall = color(78, 68, 62),
		Accent = color(120, 38, 38),
	}),
	AbandonedAsylum = definition("AbandonedAsylum", "Abandoned Asylum", "Medical horror", {
		Floor = color(72, 76, 70),
		Wall = color(142, 145, 136),
		Accent = color(102, 28, 28),
	}),
	FloodedCatacombs = definition("FloodedCatacombs", "Flooded Catacombs", "Underground tomb", {
		Floor = color(38, 48, 46),
		Wall = color(70, 82, 78),
		Accent = color(42, 92, 98),
	}),
	FogwoodCamp = definition("FogwoodCamp", "Fogwood Camp", "Cursed woodland", {
		Floor = color(42, 55, 37),
		Wall = color(61, 72, 52),
		Accent = color(95, 65, 35),
	}),
	SilentObservatory = definition("SilentObservatory", "Silent Observatory", "Cosmic isolation", {
		Floor = color(36, 41, 52),
		Wall = color(69, 76, 92),
		Accent = color(94, 72, 150),
	}),
	DrownedCarnival = definition("DrownedCarnival", "Drowned Carnival", "Flooded fairground", {
		Floor = color(58, 52, 48),
		Wall = color(116, 83, 70),
		Accent = color(155, 62, 58),
	}),
	AshenChapel = definition("AshenChapel", "Ashen Chapel", "Ruined sanctuary", {
		Floor = color(61, 58, 55),
		Wall = color(92, 88, 82),
		Accent = color(126, 74, 43),
	}),
	UndergroundStation = definition(
		"UndergroundStation",
		"The Underground Station",
		"Subway horror",
		{
			Floor = color(42, 44, 43),
			Wall = color(73, 78, 75),
			Accent = color(162, 122, 44),
		}
	),
	RedForest = definition("RedForest", "Red Forest", "Crimson woodland", {
		Floor = color(55, 36, 36),
		Wall = color(82, 48, 44),
		Accent = color(142, 42, 42),
	}),
	DeadMotel = definition("DeadMotel", "Dead Motel", "Desert roadside", {
		Floor = color(92, 82, 66),
		Wall = color(128, 116, 96),
		Accent = color(151, 52, 47),
	}),
	SnowboundLaboratory = definition(
		"SnowboundLaboratory",
		"Snowbound Laboratory",
		"Polar research",
		{
			Floor = color(150, 158, 160),
			Wall = color(196, 202, 204),
			Accent = color(78, 116, 140),
		}
	),
	HollowMines = definition("HollowMines", "The Hollow Mines", "Dark excavation", {
		Floor = color(55, 48, 42),
		Wall = color(82, 72, 62),
		Accent = color(133, 91, 42),
	}),
}

return table.freeze(catalog)
