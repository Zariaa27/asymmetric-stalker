--!strict

-- Saved player data, schema v1 (docs/GDD.md §3.2). Empty strings mean "none equipped";
-- this keeps the persisted table free of nil holes while still round-tripping cleanly.
-- This module is pure (no Roblox APIs, no `script` access) so Lune can test migrations.
export type PlayerData = {
	DataVersion: number,
	Currencies: {
		Coins: number,
		Shards: number,
	},
	Inventory: {
		Skins: { [string]: true },
		MorphSkins: { [string]: true },
		Trails: { [string]: true },
		Emotes: { [string]: true },
		Nameplates: { [string]: true },
		GadgetSkins: { [string]: true },
		Gadgets: { [string]: true },
		Crates: { [string]: number },
		Keys: { [string]: number },
	},
	Equipped: {
		HiderSkin: string,
		HunterSkin: string,
		Trail: string,
		Emote: string,
		Nameplate: string,
		MorphSkin: string,
		HiderClass: string,
		StalkerClass: string,
		Gadgets: { string },
		RadioStation: string,
	},
	Progression: {
		AccountLevel: number,
		AccountXP: number,
		SeasonXP: number,
		SeasonTier: number,
		SeasonPremium: boolean,
	},
	Mastery: { [string]: { Level: number, XP: number } },
	Stats: {
		RoundsPlayed: number,
		Escapes: number,
		EliminationsAsHunter: number,
		HunterRounds: number,
		HunterSweeps: number,
		Stuns: number,
		DecoyBaits: number,
		TotalSurvivalSeconds: number,
		CurrentStreak: number,
		BestStreak: number,
	},
	Pity: {
		HunterWeight: number,
		MissedHunterRounds: number,
		LastHunterRoundIndex: number,
		LastHunterPartnerId: number,
		VolunteerBoostActive: boolean,
	},
	Quests: {
		DailyDate: string,
		Daily: { [string]: { Progress: number, Claimed: boolean, Rerolled: boolean } },
		WeeklyDate: string,
		Weekly: { [string]: { Progress: number, Claimed: boolean } },
	},
	Monetization: {
		OwnedPasses: { [string]: true },
		GrantedProductIds: { [string]: true },
		TotalSpentRobux: number,
		LastServerWideEvent: number,
	},
	Settings: {
		MusicVolume: number,
		SfxVolume: number,
		ReducedGore: boolean,
		CameraShake: number,
		ColorblindMode: string,
		MobileButtonScale: number,
		SprintMode: string,
		ShowFps: boolean,
	},
	Flags: {
		TutorialComplete: boolean,
		LastSeenAt: number,
		CreatedAt: number,
	},
}

export type Migration = (data: any) -> any
export type Migrations = { [number]: Migration }

export type TemplateOptions = {
	DataVersion: number,
	HiderClass: string,
	StalkerClass: string,
}

local PlayerData = {}

-- Always return a new table: ProfileStore hard-copies the template for new profiles, and
-- callers must never share nested inventory tables across players.
function PlayerData.Template(options: TemplateOptions): PlayerData
	return {
		DataVersion = options.DataVersion,
		Currencies = { Coins = 0, Shards = 0 },
		Inventory = {
			Skins = {},
			MorphSkins = {},
			Trails = {},
			Emotes = {},
			Nameplates = {},
			GadgetSkins = {},
			Gadgets = {},
			Crates = {},
			Keys = {},
		},
		Equipped = {
			HiderSkin = "",
			HunterSkin = "",
			Trail = "",
			Emote = "",
			Nameplate = "",
			MorphSkin = "",
			HiderClass = options.HiderClass,
			StalkerClass = options.StalkerClass,
			Gadgets = {},
			RadioStation = "",
		},
		Progression = {
			AccountLevel = 1,
			AccountXP = 0,
			SeasonXP = 0,
			SeasonTier = 1,
			SeasonPremium = false,
		},
		Mastery = {},
		Stats = {
			RoundsPlayed = 0,
			Escapes = 0,
			EliminationsAsHunter = 0,
			HunterRounds = 0,
			HunterSweeps = 0,
			Stuns = 0,
			DecoyBaits = 0,
			TotalSurvivalSeconds = 0,
			CurrentStreak = 0,
			BestStreak = 0,
		},
		Pity = {
			HunterWeight = 1,
			MissedHunterRounds = 0,
			LastHunterRoundIndex = 0,
			LastHunterPartnerId = 0,
			VolunteerBoostActive = false,
		},
		Quests = {
			DailyDate = "",
			Daily = {},
			WeeklyDate = "",
			Weekly = {},
		},
		Monetization = {
			OwnedPasses = {},
			GrantedProductIds = {},
			TotalSpentRobux = 0,
			LastServerWideEvent = 0,
		},
		Settings = {
			MusicVolume = 0.5,
			SfxVolume = 0.7,
			ReducedGore = false,
			CameraShake = 0.5,
			ColorblindMode = "None",
			MobileButtonScale = 1,
			SprintMode = "Hold",
			ShowFps = false,
		},
		Flags = {
			TutorialComplete = false,
			LastSeenAt = 0,
			CreatedAt = 0,
		},
	}
end

-- Applies migrations keyed by source version (`migrations[0]` upgrades v0 → v1).
-- Stops at the first missing step instead of guessing; the sanitizer then fills defaults.
function PlayerData.Migrate(raw: any, targetVersion: number, migrations: Migrations): any
	local data = raw
	if type(data) ~= "table" then
		data = PlayerData.Template({
			DataVersion = targetVersion,
			HiderClass = "",
			StalkerClass = "",
		})
	end

	local version = 0
	local reported = data.DataVersion
	if type(reported) == "number" and reported == math.floor(reported) and reported >= 0 then
		version = reported
	end
	if version > targetVersion then
		version = targetVersion
	end

	while version < targetVersion do
		local migration = migrations[version]
		if migration == nil then
			break
		end

		local migrated = migration(data)
		if type(migrated) ~= "table" then
			break
		end

		data = migrated
		version += 1
		data.DataVersion = version
	end

	if type(data.DataVersion) ~= "number" then
		data.DataVersion = version
	end
	if data.DataVersion > targetVersion then
		data.DataVersion = targetVersion
	end

	return data
end

-- v0 → v1: unversioned launch profiles are already shaped like v1.
local Migrations: Migrations = {
	[0] = function(data: any): any
		return data
	end,
}

function PlayerData.MigrateToCurrent(raw: any, targetVersion: number): any
	return PlayerData.Migrate(raw, targetVersion, Migrations)
end

return PlayerData
