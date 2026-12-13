--!strict

local GameConfig = {
	Version = "0.1.0",

	-- Lobby
	MinPlayersToStart = 4,
	MaxPlayers = 12,
	IntermissionSeconds = 25,
	MapVoteWindowSeconds = 12,

	-- Round
	LoadingMapSeconds = 4,
	RoleRevealSeconds = 5,
	PrepPhaseSeconds = 30,
	RoundOverSeconds = 9,

	-- Hunt: 180s at 8 players, +5s per extra player, capped at 200s
	HuntBaseSeconds = 180,
	HuntPerExtraPlayerSeconds = 5,
	HuntMaxSeconds = 200,
}

return table.freeze(GameConfig)
