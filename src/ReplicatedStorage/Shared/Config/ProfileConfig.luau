--!strict

-- Profile schema version, storage settings, and sanitizer bounds.
-- Schema shape lives in `Shared/Types/PlayerData`; catalog IDs live in `CosmeticCatalog`.
local ProfileConfig = table.freeze({
	DataVersion = 1,
	-- Bump the key suffix or run a migration when the schema changes.
	StoreName = "PlayerData",
	-- Studio cannot always reach DataStores; use ProfileStore.Mock there so playtests work.
	UseMockInStudio = true,
	-- BindToClose must finish well inside Roblox's 30s shutdown window.
	ShutdownBudgetSeconds = 20,
	SessionRetrySeconds = 20,
	Bounds = table.freeze({
		Coins = 1_000_000_000,
		Shards = 10_000_000,
		AccountLevel = 1_000,
		AccountXP = 1_000_000_000,
		SeasonTier = 100,
		SeasonXP = 1_000_000_000,
		MasteryLevel = 20,
		MasteryXP = 1_000_000_000,
		Stat = 1_000_000_000,
		BestStreak = 10_000,
		HunterWeight = 10,
		MissedHunterRounds = 1_000,
		RoundIndex = 1_000_000_000,
		QuestProgress = 100_000,
		TotalSpentRobux = 1_000_000_000,
		Timestamp = 2_147_483_647,
		ProductIds = 500,
		GadgetSlots = 3,
		TextLength = 64,
	}),
	Settings = table.freeze({
		VolumeMin = 0,
		VolumeMax = 1,
		MobileButtonScaleMin = 0.5,
		MobileButtonScaleMax = 2,
		ColorblindModes = table.freeze({
			None = true,
			Deuteranopia = true,
			Protanopia = true,
			Tritanopia = true,
		}),
		SprintModes = table.freeze({ Hold = true, Toggle = true }),
	}),
	Defaults = table.freeze({
		HiderClass = "Mimic",
		StalkerClass = "Warden",
	}),
})

return ProfileConfig
