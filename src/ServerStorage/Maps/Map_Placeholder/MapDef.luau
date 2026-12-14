--!strict

-- Placeholder map definition. The launch roster target is 12 maps, each capped at 12 players;
-- real map geometry, spawn rings, and OOB volumes land in M1-06/M2.
local MapDef = {
	Id = "Placeholder",
	DisplayName = "Placeholder Map",
	MaxPlayers = 12,
	ZoneStages = 3,
}

return table.freeze(MapDef)
