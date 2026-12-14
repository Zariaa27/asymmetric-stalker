--!strict

local GameConfig = {
	Version = "0.1.0",

	-- Lobby / server roster. Round phase timings live in RoundConfig.
	MinPlayersToStart = 4,
	MaxPlayers = 12,
	SoloModeEnabled = true,
}

return table.freeze(GameConfig)
