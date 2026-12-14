--!strict

local QuestConfig = table.freeze({
	Daily = table.freeze({
		SurviveRounds = table.freeze({ Target = 2, RewardCoins = 60 }),
		StunHunter = table.freeze({ Target = 2, RewardCoins = 90 }),
		WinHunter = table.freeze({ Target = 1, RewardCoins = 120 }),
	}),
	Weekly = table.freeze({
		Target = 5,
		RewardCoins = 500,
		RewardCrate = 1,
	}),
	RerollsPerDay = 1,
})

return QuestConfig
