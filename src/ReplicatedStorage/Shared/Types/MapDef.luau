--!strict

export type Bounds = {
	Min: Vector3,
	Max: Vector3,
	SafeSamples: { Vector3 }?,
}

export type MapDef = {
	Id: string,
	DisplayName: string,
	Theme: string,
	MaxPlayers: number,
	ZoneStages: number,
	Bounds: Bounds,
	SpawnPoints: { Vector3 },
	HunterSpawn: Vector3,
	Palette: { [string]: Color3 },
}

local MapTypes = {}
return MapTypes
