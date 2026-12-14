--!strict

-- M1-05 role selection tuning. Pure role code reads only this module.
local RoleConfig = table.freeze({
	MinPlayers = 4,
	SecondHunterMinPlayers = 10,
	PityPerMiss = 0.55,
	VolunteerBoost = 2.5,
	PassBoost = 1,
	HunterBiasPerMiss = 0.35,
	HunterBiasCap = 1.5,
	HardFloorMisses = 5,
	RecentHunterRounds = 2,
	DeclinedRoundReset = 2,
	MissedHunterRoundsMax = 6,
	ExcludePartnerRounds = 2,
})

return RoleConfig
