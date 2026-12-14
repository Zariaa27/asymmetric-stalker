--!strict

-- M2 supporter/private lobby customization. Cosmetic supporter-only; no paid combat advantages.
local PrivateLobbyConfig = table.freeze({
	MaxPlayers = 12,
	MinPlayers = 4,
	HunterModes = table.freeze({ One = true, Two = true }),
	PresetDurations = table.freeze({ Fast = 150, Standard = 180, Long = 200 }),
	MapRotationSize = 12,
	SupporterPassId = "PrivateLobbies",
})

return PrivateLobbyConfig
