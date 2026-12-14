--!strict

-- Game-mode selection contract. Solo is only offered when one player is in the
-- server; multiplayer waits for the configured minimum roster and requires every
-- player to opt in before a round can start.

local ModeConfig = {
	Solo = "Solo",
	Multiplayer = "Multiplayer",
	Waiting = "Waiting",

	MinMultiplayerPlayers = 4,
	SoloEnabled = true,
}

return table.freeze(ModeConfig)
