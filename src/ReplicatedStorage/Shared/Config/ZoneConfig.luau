--!strict

-- M2-06 static three-stage zones and hunt escalation thresholds.
local ZoneConfig = table.freeze({
	Stages = table.freeze({
		Stage1 = table.freeze({ Radius = 38, RemainingSeconds = 60 }),
		Stage2 = table.freeze({ Radius = 28, RemainingSeconds = 45 }),
		Stage3 = table.freeze({ Radius = 18, RemainingSeconds = 15 }),
	}),
	Escalation = table.freeze({
		At60 = table.freeze({ HunterSpeedBonus = 1.5, HiderRegenPenalty = 0.20 }),
		At45 = table.freeze({ Stage = "Stage2", ExposedPingSeconds = 5 }),
		At30 = table.freeze({ HunterRadarEvery = 12, HiderFinalSprint = 2 }),
		At15 = table.freeze({ Stage = "Stage3", HunterSpeedBonus = 2 }),
	}),
})

return ZoneConfig
