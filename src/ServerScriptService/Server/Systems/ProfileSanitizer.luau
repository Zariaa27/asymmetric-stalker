--!strict

-- Pure profile sanitizer: no Roblox APIs, no `script` access, so it runs in Lune tests.
-- Every saved section is rebuilt field by field; unknown keys and unknown catalog IDs are
-- dropped, numbers are clamped, and wrong types fall back to the schema template.

export type SanitizerOptions = {
	DataVersion: number,
	Limits: any,
	Settings: any,
	Defaults: any,
	Catalog: any,
	Template: () -> any,
}

local ProfileSanitizer = {}
ProfileSanitizer.__index = ProfileSanitizer

local EMPTY = table.freeze({}) :: { [string]: any }

local function asTable(value: any): any
	if type(value) == "table" then
		return value
	end
	return {}
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function clampInt(value: any, min: number, max: number, fallback: number): number
	if not isFinite(value) then
		return fallback
	end

	local floored = math.floor(value)
	if floored < min then
		return min
	elseif floored > max then
		return max
	end
	return floored
end

local function clampFloat(value: any, min: number, max: number, fallback: number): number
	if not isFinite(value) then
		return fallback
	end

	if value < min then
		return min
	elseif value > max then
		return max
	end
	return value
end

local function asBool(value: any, fallback: boolean): boolean
	if type(value) == "boolean" then
		return value
	end
	return fallback
end

local function asEnum(value: any, allowed: any, fallback: string): string
	if type(value) == "string" and allowed[value] == true then
		return value
	end
	return fallback
end

local function catalogSet(catalog: any, key: string): { [string]: any }
	local set = catalog[key]
	if type(set) == "table" then
		return set
	end
	return EMPTY
end

local function sanitizeSet(value: any, allowed: any): { [string]: true }
	local result: { [string]: true } = {}
	if type(value) ~= "table" then
		return result
	end

	for key, flag in value do
		if type(key) == "string" and flag == true and allowed[key] == true then
			result[key] = true
		end
	end
	return result
end

local function sanitizeCounters(value: any, allowed: any, maxCount: number): { [string]: number }
	local result: { [string]: number } = {}
	if type(value) ~= "table" then
		return result
	end

	for key, count in value do
		if type(key) == "string" and allowed[key] == true then
			result[key] = clampInt(count, 0, maxCount, 0)
		end
	end
	return result
end

local function sanitizeProductIds(value: any, maxKeys: number): { [string]: true }
	local result: { [string]: true } = {}
	if type(value) ~= "table" then
		return result
	end

	local count = 0
	for key, flag in value do
		if count >= maxKeys then
			break
		end
		if type(key) == "string" and key:match("^%d+$") ~= nil and flag == true then
			result[key] = true
			count += 1
		end
	end
	return result
end

local function sanitizeGadgetList(value: any, allowed: any, maxSlots: number): { string }
	local result: { string } = {}
	if type(value) ~= "table" then
		return result
	end

	local seen: { [string]: true } = {}
	for _, gadgetId in ipairs(value) do
		if
			type(gadgetId) == "string"
			and allowed[gadgetId] == true
			and seen[gadgetId] ~= true
			and #result < maxSlots
		then
			seen[gadgetId] = true
			table.insert(result, gadgetId)
		end
	end
	return result
end

local function sanitizeMastery(
	value: any,
	classes: any,
	maxLevel: number,
	maxXp: number
): { [string]: any }
	local result: { [string]: any } = {}
	if type(value) ~= "table" then
		return result
	end

	for classId, entry in value do
		if type(classId) == "string" and classes[classId] == true and type(entry) == "table" then
			result[classId] = {
				Level = clampInt(entry.Level, 0, maxLevel, 0),
				XP = clampInt(entry.XP, 0, maxXp, 0),
			}
		end
	end
	return result
end

local function sanitizeQuests(
	value: any,
	questIds: any,
	maxProgress: number,
	withReroll: boolean
): { [string]: any }
	local result: { [string]: any } = {}
	if type(value) ~= "table" then
		return result
	end

	for questId, entry in value do
		if type(questId) == "string" and questIds[questId] == true and type(entry) == "table" then
			local quest: { [string]: any } = {
				Progress = clampInt(entry.Progress, 0, maxProgress, 0),
				Claimed = asBool(entry.Claimed, false),
			}
			if withReroll then
				quest.Rerolled = asBool(entry.Rerolled, false)
			end
			result[questId] = quest
		end
	end
	return result
end

local function sanitizeDate(value: any): string
	if type(value) ~= "string" then
		return ""
	end

	local text: string = value
	if text:match("^%d%d%d%d%-%d%d%-%d%d$") == nil then
		return ""
	end
	return text
end

function ProfileSanitizer.new(options: SanitizerOptions): any
	assert(type(options.Template) == "function", "ProfileSanitizer requires a Template function")
	assert(type(options.DataVersion) == "number", "ProfileSanitizer requires DataVersion")

	return setmetatable({
		_dataVersion = options.DataVersion,
		_limits = options.Limits,
		_settings = options.Settings,
		_defaults = options.Defaults,
		_catalog = options.Catalog,
		_template = options.Template,
	}, ProfileSanitizer)
end

function ProfileSanitizer:Sanitize(raw: any): { [string]: any }
	local template = self._template()
	if type(raw) ~= "table" then
		return template
	end

	local bounds = self._limits
	local rules = self._settings
	local defaults = self._defaults
	local catalog = self._catalog

	local currencies = asTable(raw.Currencies)
	local inventory = asTable(raw.Inventory)
	local equipped = asTable(raw.Equipped)
	local progression = asTable(raw.Progression)
	local mastery = asTable(raw.Mastery)
	local stats = asTable(raw.Stats)
	local pity = asTable(raw.Pity)
	local quests = asTable(raw.Quests)
	local monetization = asTable(raw.Monetization)
	local settings = asTable(raw.Settings)
	local flags = asTable(raw.Flags)

	local gamePasses = catalogSet(catalog, "Passes")
	local questIds = catalogSet(catalog, "Quests")

	return {
		DataVersion = self._dataVersion,
		Currencies = {
			Coins = clampInt(currencies.Coins, 0, bounds.Coins, template.Currencies.Coins),
			Shards = clampInt(currencies.Shards, 0, bounds.Shards, template.Currencies.Shards),
		},
		Inventory = {
			Skins = sanitizeSet(inventory.Skins, catalogSet(catalog, "Skins")),
			MorphSkins = sanitizeSet(inventory.MorphSkins, catalogSet(catalog, "MorphSkins")),
			Trails = sanitizeSet(inventory.Trails, catalogSet(catalog, "Trails")),
			Emotes = sanitizeSet(inventory.Emotes, catalogSet(catalog, "Emotes")),
			Nameplates = sanitizeSet(inventory.Nameplates, catalogSet(catalog, "Nameplates")),
			GadgetSkins = sanitizeSet(inventory.GadgetSkins, catalogSet(catalog, "GadgetSkins")),
			Gadgets = sanitizeSet(inventory.Gadgets, catalogSet(catalog, "Gadgets")),
			Crates = sanitizeCounters(inventory.Crates, catalogSet(catalog, "Crates"), bounds.Stat),
			Keys = sanitizeCounters(inventory.Keys, catalogSet(catalog, "Keys"), bounds.Stat),
		},
		Equipped = {
			HiderSkin = asEnum(equipped.HiderSkin, catalogSet(catalog, "Skins"), ""),
			HunterSkin = asEnum(equipped.HunterSkin, catalogSet(catalog, "Skins"), ""),
			Trail = asEnum(equipped.Trail, catalogSet(catalog, "Trails"), ""),
			Emote = asEnum(equipped.Emote, catalogSet(catalog, "Emotes"), ""),
			Nameplate = asEnum(equipped.Nameplate, catalogSet(catalog, "Nameplates"), ""),
			MorphSkin = asEnum(equipped.MorphSkin, catalogSet(catalog, "MorphSkins"), ""),
			HiderClass = asEnum(
				equipped.HiderClass,
				catalogSet(catalog, "HiderClasses"),
				defaults.HiderClass
			),
			StalkerClass = asEnum(
				equipped.StalkerClass,
				catalogSet(catalog, "StalkerClasses"),
				defaults.StalkerClass
			),
			Gadgets = sanitizeGadgetList(
				equipped.Gadgets,
				catalogSet(catalog, "Gadgets"),
				bounds.GadgetSlots
			),
			RadioStation = asEnum(equipped.RadioStation, catalogSet(catalog, "RadioStations"), ""),
		},
		Progression = {
			AccountLevel = clampInt(
				progression.AccountLevel,
				1,
				bounds.AccountLevel,
				template.Progression.AccountLevel
			),
			AccountXP = clampInt(progression.AccountXP, 0, bounds.AccountXP, 0),
			SeasonXP = clampInt(progression.SeasonXP, 0, bounds.SeasonXP, 0),
			SeasonTier = clampInt(
				progression.SeasonTier,
				1,
				bounds.SeasonTier,
				template.Progression.SeasonTier
			),
			SeasonPremium = asBool(progression.SeasonPremium, false),
		},
		Mastery = sanitizeMastery(
			mastery,
			catalogSet(catalog, "HiderClasses"),
			bounds.MasteryLevel,
			bounds.MasteryXP
		),
		Stats = {
			RoundsPlayed = clampInt(stats.RoundsPlayed, 0, bounds.Stat, 0),
			Escapes = clampInt(stats.Escapes, 0, bounds.Stat, 0),
			EliminationsAsHunter = clampInt(stats.EliminationsAsHunter, 0, bounds.Stat, 0),
			HunterRounds = clampInt(stats.HunterRounds, 0, bounds.Stat, 0),
			HunterSweeps = clampInt(stats.HunterSweeps, 0, bounds.Stat, 0),
			Stuns = clampInt(stats.Stuns, 0, bounds.Stat, 0),
			DecoyBaits = clampInt(stats.DecoyBaits, 0, bounds.Stat, 0),
			TotalSurvivalSeconds = clampInt(stats.TotalSurvivalSeconds, 0, bounds.Stat, 0),
			CurrentStreak = clampInt(stats.CurrentStreak, 0, bounds.BestStreak, 0),
			BestStreak = clampInt(stats.BestStreak, 0, bounds.BestStreak, 0),
		},
		Pity = {
			HunterWeight = clampFloat(
				pity.HunterWeight,
				0,
				bounds.HunterWeight,
				template.Pity.HunterWeight
			),
			MissedHunterRounds = clampInt(pity.MissedHunterRounds, 0, bounds.MissedHunterRounds, 0),
			LastHunterRoundIndex = clampInt(pity.LastHunterRoundIndex, 0, bounds.RoundIndex, 0),
			LastHunterPartnerId = clampInt(pity.LastHunterPartnerId, 0, bounds.RoundIndex, 0),
			VolunteerBoostActive = asBool(pity.VolunteerBoostActive, false),
		},
		Quests = {
			DailyDate = sanitizeDate(quests.DailyDate),
			Daily = sanitizeQuests(quests.Daily, questIds, bounds.QuestProgress, true),
			WeeklyDate = sanitizeDate(quests.WeeklyDate),
			Weekly = sanitizeQuests(quests.Weekly, questIds, bounds.QuestProgress, false),
		},
		Monetization = {
			OwnedPasses = sanitizeSet(monetization.OwnedPasses, gamePasses),
			GrantedProductIds = sanitizeProductIds(
				monetization.GrantedProductIds,
				bounds.ProductIds
			),
			TotalSpentRobux = clampInt(monetization.TotalSpentRobux, 0, bounds.TotalSpentRobux, 0),
			LastServerWideEvent = clampInt(
				monetization.LastServerWideEvent,
				0,
				bounds.Timestamp,
				0
			),
		},
		Settings = {
			MusicVolume = clampFloat(
				settings.MusicVolume,
				rules.VolumeMin,
				rules.VolumeMax,
				template.Settings.MusicVolume
			),
			SfxVolume = clampFloat(
				settings.SfxVolume,
				rules.VolumeMin,
				rules.VolumeMax,
				template.Settings.SfxVolume
			),
			ReducedGore = asBool(settings.ReducedGore, false),
			CameraShake = clampFloat(
				settings.CameraShake,
				rules.VolumeMin,
				rules.VolumeMax,
				template.Settings.CameraShake
			),
			ColorblindMode = asEnum(
				settings.ColorblindMode,
				rules.ColorblindModes,
				template.Settings.ColorblindMode
			),
			MobileButtonScale = clampFloat(
				settings.MobileButtonScale,
				rules.MobileButtonScaleMin,
				rules.MobileButtonScaleMax,
				template.Settings.MobileButtonScale
			),
			SprintMode = asEnum(
				settings.SprintMode,
				rules.SprintModes,
				template.Settings.SprintMode
			),
			ShowFps = asBool(settings.ShowFps, false),
		},
		Flags = {
			TutorialComplete = asBool(flags.TutorialComplete, false),
			LastSeenAt = clampInt(flags.LastSeenAt, 0, bounds.Timestamp, 0),
			CreatedAt = clampInt(flags.CreatedAt, 0, bounds.Timestamp, 0),
		},
	}
end

return ProfileSanitizer
