--!strict

local LiveOpsConfig = table.freeze({
	SoftLaunchServerCount = 12,
	CrashFreeTarget = 0.99,
	D1Target = 0.25,
	D7Target = 0.10,
	MidTierAndroidFpsTarget = 55,
	MobileTargetFps = 60,
	MemorySoakMinutes = 30,
	BattlePassTiers = 50,
	BattlePassWeeks = 8,
	LeaderboardResetSeconds = 604800,
})

return LiveOpsConfig
