--!strict

return function(h: any)
	local StalkerConfig = require("../../src/ReplicatedStorage/Shared/Config/StalkerConfig")
	local StalkerClassRules =
		require("../../src/ServerScriptService/Server/Systems/StalkerClassRules")

	h:Test("all documented stalker classes are allowlisted", function()
		assert(StalkerClassRules.IsValidClass("Warden", StalkerConfig), "Warden should exist")
		assert(StalkerClassRules.IsValidClass("Stalker", StalkerConfig), "Stalker should exist")
		assert(StalkerClassRules.IsValidClass("Puppeteer", StalkerConfig), "Puppeteer should exist")
	end)

	h:Test("unknown stalker class falls back to Warden", function()
		local applied = StalkerClassRules.Apply({
			ClassId = "Unknown",
			WalkSpeed = 0,
			ChaseSpeed = 0,
			Owned = true,
		}, StalkerConfig)
		assert(applied.ClassId == "Warden", "unknown class should fallback")
		assert(applied.WalkSpeed == 17, "fallback speed should be 17")
		assert(applied.ChaseSpeed == 19.5, "fallback chase speed should be 19.5")
	end)

	h:Test("Warden ability values match GDD", function()
		local warden = StalkerConfig.Classes.Warden
		assert(warden.SweepRange == 30, "Warden sweep should be 30 studs")
		assert(warden.SweepDuration == 1.2, "Warden sweep should last 1.2s")
		assert(warden.SnareCount == 3, "Warden should start with 3 snares")
	end)
end
