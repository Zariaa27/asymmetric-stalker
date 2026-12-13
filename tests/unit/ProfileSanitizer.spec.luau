--!strict

return function(h: any)
	local ProfileConfig = require("../../src/ReplicatedStorage/Shared/Config/ProfileConfig")
	local CosmeticCatalog = require("../../src/ReplicatedStorage/Shared/Config/CosmeticCatalog")
	local PlayerData = require("../../src/ReplicatedStorage/Shared/Types/PlayerData")
	local ProfileSanitizer =
		require("../../src/ServerScriptService/Server/Systems/ProfileSanitizer")

	local function deepEqual(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, value in a do
			if not deepEqual(value, b[key]) then
				return false
			end
		end
		for key in b do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	local function newTemplate(): any
		return PlayerData.Template({
			DataVersion = ProfileConfig.DataVersion,
			HiderClass = ProfileConfig.Defaults.HiderClass,
			StalkerClass = ProfileConfig.Defaults.StalkerClass,
		})
	end

	local function catalogWith(overrides: { [string]: any }): { [string]: any }
		local catalog = table.clone(CosmeticCatalog) :: { [string]: any }
		for key, value in overrides do
			catalog[key] = value
		end
		return catalog
	end

	local function newSanitizer(catalog: { [string]: any }?): any
		return ProfileSanitizer.new({
			DataVersion = ProfileConfig.DataVersion,
			Limits = ProfileConfig.Bounds,
			Settings = ProfileConfig.Settings,
			Defaults = ProfileConfig.Defaults,
			Catalog = catalog or CosmeticCatalog,
			Template = newTemplate,
		})
	end

	local catalog = catalogWith({
		Skins = { skin_a = true },
		MorphSkins = { chair = true },
		Trails = { trail_a = true },
		Emotes = { wave = true },
		Nameplates = { plate_a = true },
		GadgetSkins = { decoy_gold = true },
		Gadgets = { decoy = true, snare = true },
		Crates = { crate_basic = true },
		Keys = { key_basic = true },
		Quests = { daily_escape = true },
		Passes = { vip = true },
		RadioStations = { station_a = true },
	})

	local sanitizer = newSanitizer(catalog)

	h:Test("unknown catalog IDs are dropped and known IDs kept", function()
		local data = sanitizer:Sanitize({
			Inventory = {
				Skins = { skin_a = true, skin_unknown = true },
				Trails = { trail_unknown = true },
				Gadgets = { decoy = true, nuke = true },
				Keys = { key_basic = 2, key_unknown = 5 },
			},
			Equipped = {
				HiderSkin = "skin_unknown",
				HiderClass = "Ghost",
				Trail = "trail_a",
				Gadgets = { "decoy", "nuke" },
				RadioStation = "station_unknown",
			},
			Mastery = {
				Mimic = { Level = 3, XP = 40 },
				Ghost = { Level = 99, XP = 999 },
			},
			Quests = {
				Daily = {
					daily_escape = { Progress = 1, Claimed = false, Rerolled = false },
					daily_unknown = { Progress = 5 },
				},
			},
		})

		assert(data.Inventory.Skins.skin_a == true, "known skin should survive")
		assert(data.Inventory.Skins.skin_unknown == nil, "unknown skin should be dropped")
		assert(data.Inventory.Trails.trail_unknown == nil, "unknown trail should be dropped")
		assert(data.Inventory.Gadgets.decoy == true, "known gadget should survive")
		assert(data.Inventory.Gadgets.nuke == nil, "unknown gadget should be dropped")
		assert(data.Inventory.Keys.key_basic == 2, "known key count should survive")
		assert(data.Inventory.Keys.key_unknown == nil, "unknown key should be dropped")
		assert(data.Equipped.HiderSkin == "", "unknown equipped skin resets to none")
		assert(data.Equipped.Trail == "trail_a", "known equipped trail should survive")
		assert(data.Equipped.HiderClass == "Mimic", "unknown class resets to default")
		assert(data.Equipped.RadioStation == "", "unknown radio station resets to none")
		assert(#data.Equipped.Gadgets == 1, "unknown equipped gadget should be dropped")
		assert(data.Mastery.Mimic.Level == 3, "known mastery should survive")
		assert(data.Mastery.Ghost == nil, "unknown mastery class should be dropped")
		assert(data.Quests.Daily.daily_escape.Progress == 1, "known quest should survive")
		assert(data.Quests.Daily.daily_unknown == nil, "unknown quest should be dropped")
	end)

	h:Test("currency is coerced and clamped", function()
		local data = sanitizer:Sanitize({ Currencies = { Coins = -50, Shards = math.huge } })
		assert(data.Currencies.Coins == 0, "negative coins clamp to zero")
		assert(data.Currencies.Shards == 0, "infinite shards fall back to zero")

		data = sanitizer:Sanitize({ Currencies = { Coins = 1e12, Shards = 2.9 } })
		assert(
			data.Currencies.Coins == ProfileConfig.Bounds.Coins,
			"coins clamp to the upper bound"
		)
		assert(data.Currencies.Shards == 2, "shards floor to an integer")

		data = sanitizer:Sanitize({ Currencies = "lots" })
		assert(data.Currencies.Coins == 0, "non-table currency section falls back to defaults")
	end)

	h:Test("a non-table profile returns a fresh template", function()
		local first = sanitizer:Sanitize("garbage")
		local second = sanitizer:Sanitize(nil)

		assert(first.DataVersion == ProfileConfig.DataVersion, "version comes from config")
		assert(first.Currencies.Coins == 0, "default coins are zero")
		assert(
			first.Settings.MusicVolume == newTemplate().Settings.MusicVolume,
			"settings use template defaults"
		)
		assert(first ~= second, "each sanitize call returns a new table")
		assert(first.Inventory.Skins ~= second.Inventory.Skins, "nested tables are not shared")
	end)

	h:Test("unknown top-level keys are dropped", function()
		local data = sanitizer:Sanitize({ Hacked = true, Currencies = { Coins = 10 } })
		assert(data.Hacked == nil, "unknown key should be dropped")
		assert(data.Currencies.Coins == 10, "known key should survive")

		local template = newTemplate()
		for key in data do
			assert(template[key] ~= nil, `unexpected top-level key: {key}`)
		end
	end)

	h:Test("settings clamp and fall back to valid enums", function()
		local data = sanitizer:Sanitize({
			Settings = {
				MusicVolume = 5,
				SfxVolume = -1,
				ReducedGore = "yes",
				CameraShake = 0.25,
				ColorblindMode = "Rainbow",
				MobileButtonScale = 10,
				SprintMode = "Toggle",
				ShowFps = true,
			},
		})

		assert(data.Settings.MusicVolume == 1, "volume clamps to max")
		assert(data.Settings.SfxVolume == 0, "volume clamps to min")
		assert(data.Settings.ReducedGore == false, "non-boolean gore flag falls back")
		assert(data.Settings.CameraShake == 0.25, "valid float is preserved")
		assert(data.Settings.ColorblindMode == "None", "unknown enum falls back")
		assert(data.Settings.MobileButtonScale == 2, "button scale clamps")
		assert(data.Settings.SprintMode == "Toggle", "known enum survives")
		assert(data.Settings.ShowFps == true, "boolean survives")
	end)

	h:Test("progression, stats, and pity are bounded", function()
		local data = sanitizer:Sanitize({
			Progression = {
				AccountLevel = -3,
				AccountXP = math.huge,
				SeasonTier = 999,
				SeasonXP = 10,
				SeasonPremium = 1,
			},
			Stats = { RoundsPlayed = -1, Escapes = 5.9, BestStreak = 1e12 },
			Pity = {
				HunterWeight = 99,
				MissedHunterRounds = -2,
				LastHunterPartnerId = 1e12,
				VolunteerBoostActive = "yes",
			},
		})

		assert(data.Progression.AccountLevel == 1, "level floor is 1")
		assert(data.Progression.AccountXP == 0, "infinite XP falls back")
		assert(data.Progression.SeasonTier == ProfileConfig.Bounds.SeasonTier, "tier clamps")
		assert(data.Progression.SeasonPremium == false, "non-boolean premium flag falls back")
		assert(data.Stats.RoundsPlayed == 0, "negative stat clamps")
		assert(data.Stats.Escapes == 5, "stat floors")
		assert(data.Stats.BestStreak == ProfileConfig.Bounds.BestStreak, "stat clamps to bound")
		assert(data.Pity.HunterWeight == ProfileConfig.Bounds.HunterWeight, "weight clamps")
		assert(data.Pity.MissedHunterRounds == 0, "missed rounds clamp")
		assert(
			data.Pity.LastHunterPartnerId == ProfileConfig.Bounds.RoundIndex,
			"partner id clamps"
		)
		assert(data.Pity.VolunteerBoostActive == false, "non-boolean pity flag falls back")
	end)

	h:Test("quest dates, progress, and reroll fields are sanitized", function()
		local data = sanitizer:Sanitize({
			Quests = {
				DailyDate = "2026-12-13",
				Daily = {
					daily_escape = { Progress = -5, Claimed = "yes", Rerolled = true },
				},
				WeeklyDate = "13/12/2026",
				Weekly = {
					daily_escape = { Progress = 1e9, Claimed = false, Rerolled = true },
				},
			},
		})

		assert(data.Quests.DailyDate == "2026-12-13", "ISO date survives")
		assert(data.Quests.Daily.daily_escape.Progress == 0, "negative progress clamps")
		assert(data.Quests.Daily.daily_escape.Claimed == false, "non-boolean claimed falls back")
		assert(data.Quests.Daily.daily_escape.Rerolled == true, "daily reroll survives")
		assert(data.Quests.WeeklyDate == "", "non-ISO date resets")
		assert(
			data.Quests.Weekly.daily_escape.Progress == ProfileConfig.Bounds.QuestProgress,
			"progress clamps"
		)
		assert(
			data.Quests.Weekly.daily_escape.Rerolled == nil,
			"weekly quests do not persist reroll"
		)
	end)

	h:Test("equipped gadget list is deduplicated and capped", function()
		local data = sanitizer:Sanitize({
			Equipped = { Gadgets = { "decoy", "decoy", "snare", "nuke" } },
		})

		assert(#data.Equipped.Gadgets == 2, "duplicates and unknown IDs are dropped")
		assert(data.Equipped.Gadgets[1] == "decoy", "first valid gadget is kept")
		assert(data.Equipped.Gadgets[2] == "snare", "second valid gadget is kept")
	end)

	h:Test("product grants keep numeric IDs only and are capped", function()
		local products: { [string]: true } = {}
		for index = 1, ProfileConfig.Bounds.ProductIds + 10 do
			products[tostring(index)] = true
		end
		products["not-a-number"] = true

		local data = sanitizer:Sanitize({ Monetization = { GrantedProductIds = products } })
		local count = 0
		for _ in data.Monetization.GrantedProductIds do
			count += 1
		end

		assert(count == ProfileConfig.Bounds.ProductIds, "product grants are capped")
		assert(
			data.Monetization.GrantedProductIds["not-a-number"] == nil,
			"non-numeric product ID is dropped"
		)
	end)

	h:Test("template round-trips and sanitize is idempotent", function()
		local template = newTemplate()
		local once = sanitizer:Sanitize(template)
		local twice = sanitizer:Sanitize(once)

		assert(deepEqual(once, template), "sanitizing the template preserves every field")
		assert(deepEqual(twice, once), "sanitize is idempotent")
	end)

	h:Test("malformed profiles never throw", function()
		math.randomseed(20261213)

		local function randomValue(depth: number): any
			local kind = math.random(1, 7)
			if kind == 1 then
				return nil
			elseif kind == 2 then
				return math.random() < 0.5
			elseif kind == 3 then
				return (math.random() - 0.5) * 1e12
			elseif kind == 4 then
				return math.random(0, 1000)
			elseif kind == 5 then
				return string.rep("x", math.random(0, 80))
			elseif kind == 6 then
				return math.huge
			end

			if depth <= 0 then
				return nil
			end

			local value: { [string]: any } = {}
			for index = 1, math.random(0, 10) do
				value["k" .. index] = randomValue(depth - 1)
			end
			return value
		end

		for index = 1, 500 do
			local raw = randomValue(2)
			local ok, err = pcall(function()
				local data = sanitizer:Sanitize(raw)
				assert(data.DataVersion == ProfileConfig.DataVersion, "version is always current")
			end)
			assert(ok, `sanitizer threw on iteration {index}: {err}`)
		end
	end)
end
