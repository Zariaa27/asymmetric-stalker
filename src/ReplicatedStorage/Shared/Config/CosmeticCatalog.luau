--!strict

-- Allowlist of every persistent ID. The sanitizer drops anything not listed here, so a
-- removed or renamed item cannot linger in saved profiles. Empty sets are intentional:
-- content is added as each catalog ships (M2 cosmetics, M3 shop/crates).
local CosmeticCatalog = table.freeze({
	Skins = table.freeze({}),
	MorphSkins = table.freeze({}),
	Trails = table.freeze({}),
	Emotes = table.freeze({}),
	Nameplates = table.freeze({}),
	GadgetSkins = table.freeze({}),
	Gadgets = table.freeze({}),
	Crates = table.freeze({}),
	Keys = table.freeze({}),
	Quests = table.freeze({}),
	Passes = table.freeze({}),
	RadioStations = table.freeze({}),
	HiderClasses = table.freeze({ Mimic = true, Sprinter = true, Tinkerer = true }),
	StalkerClasses = table.freeze({ Warden = true, Stalker = true, Puppeteer = true }),
})

return CosmeticCatalog
