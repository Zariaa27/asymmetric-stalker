--!strict

local SoloConfig = table.freeze({
	Enabled = true,
	DetectionIntervalSeconds = 2,
	SearchMemorySeconds = 10,
	PathRefreshSeconds = 1.5,
	AttackCooldownSeconds = 1.1,
	AttackRange = 7,
	AttackDamage = 30,
	DetectionPercent = table.freeze({
		Far = 3,
		Mid = 8,
		Near = 18,
		Close = 35,
		SprintBonus = 12,
		CrouchPenalty = 8,
	}),
})

return SoloConfig
