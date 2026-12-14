--!strict

-- M1-08 payout stub. Real ledger and purchase protections land in M3.
local EconomyConfig = table.freeze({
	ParticipationCoins = 10,
	EscapeCoins = 30,
	HunterEliminationCoins = 30,
	HunterSweepBonusCoins = 50,
	HunterAbandonedPenalty = 0,
	MvpBonusCoins = 20,
})

return EconomyConfig
