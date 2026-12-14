--!strict

-- Server-owned map tuning and recovery constants.
local MapConfig = table.freeze({
	MaxPlayers = 12,
	ZoneStages = 3,
	OobSweepSeconds = 2,
	OobGraceSeconds = 6,
	StreamingTargetRadius = 512,
	StreamingMinRadius = 64,
	MaxPartsPerMap = 700,
	SpawnRingRadius = 14,
	HunterSpawnOffset = { X = 0, Y = 5, Z = -24 },
})

return MapConfig
