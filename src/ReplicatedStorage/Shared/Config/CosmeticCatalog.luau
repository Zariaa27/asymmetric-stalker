--!strict

-- Allowlist of every persistent ID. The sanitizer drops anything not listed here, so a
-- removed or renamed item cannot linger in saved profiles. Empty sets are intentional:
-- content is added as each catalog ships (M2 cosmetics, M3 shop/crates).
local CosmeticCatalog = table.freeze({
	Skins = table.freeze({
		AshenSurvivor = true,
		RustedStalker = true,
		LanternKeeper = true,
	}),
	MorphSkins = table.freeze({ FadedMannequin = true }),
	Trails = table.freeze({ GraveMist = true, BasicTrail = true }),
	Emotes = table.freeze({ Shiver = true, Panic = true, BasicEmote = true }),
	Nameplates = table.freeze({ LastOne = true, BasicNameplate = true }),
	GadgetSkins = table.freeze({ RustedKit = true }),
	Gadgets = table.freeze({ Decoy = true, Flashbang = true, Smoke = true, Snare = true }),
	Crates = table.freeze({ Standard = true }),
	Keys = table.freeze({ Standard = true }),
	Quests = table.freeze({
		SurviveRounds = true,
		StunHunter = true,
		WinHunter = true,
		EscapeRound = true,
		PlayHunter = true,
		WeeklyRounds = true,
	}),
	Passes = table.freeze({
		VIP = true,
		HunterBias = true,
		ExtraGadgetSlot = true,
		Supporter = true,
	}),
	RadioStations = table.freeze({}),
	HiderClasses = table.freeze({ Mimic = true, Sprinter = true, Tinkerer = true }),
	StalkerClasses = table.freeze({ Warden = true, Stalker = true, Puppeteer = true }),
})

return CosmeticCatalog
