--!strict

-- M3 economy constants. No Robux-to-coins conversion.
local EconomyConfig = table.freeze({
	ParticipationCoins = 10,
	SurvivalPer6Seconds = 1,
	SurvivalCap = 30,
	EscapeCoins = 80,
	StunCoins = 12,
	DecoyBaitCoins = 15,
	HunterEliminationCoins = 30,
	HunterSweepBonusCoins = 120,
	FirstWinOfDayCoins = 100,
	MvpBonusCoins = 20,
	CrateCost = 300,
	ServerTwoXDurationSeconds = 1800,
	ServerTwoXCooldownSeconds = 7200,
	CoinsMax = 1_000_000_000,
	ShardsMax = 10_000_000,
	LobbyMinPlayers = 6,
	LobbyMaxPlayers = 12,
	LobbyMinMultiplier = 0.85,
	LobbyMaxMultiplier = 1.15,
	EscapeStreak = table.freeze({
		At3 = 1.15,
		At5 = 1.30,
		At10 = 1.50,
	}),
})

return EconomyConfig
