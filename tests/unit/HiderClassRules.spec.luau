--!strict

return function(h: any)
	local HiderConfig = require("../../src/ReplicatedStorage/Shared/Config/HiderConfig")
	local HiderClassRules = require("../../src/ServerScriptService/Server/Systems/HiderClassRules")

	h:Test("all documented hider classes are allowlisted", function()
		assert(HiderClassRules.IsValidClass("Mimic", HiderConfig), "Mimic should exist")
		assert(HiderClassRules.IsValidClass("Sprinter", HiderConfig), "Sprinter should exist")
		assert(HiderClassRules.IsValidClass("Tinkerer", HiderConfig), "Tinkerer should exist")
	end)

	h:Test("unknown classes fall back to Mimic", function()
		local applied = HiderClassRules.Apply({
			ClassId = "Unknown",
			Stamina = 0,
			WalkSpeed = 0,
			Owned = true,
		}, HiderConfig)
		assert(applied.ClassId == "Mimic", "unknown class should fallback")
		assert(applied.Stamina == 130, "fallback stamina should be 130")
		assert(applied.WalkSpeed == 24, "fallback speed should be 24")
	end)

	h:Test("Sprinter burst values match GDD", function()
		local sprinter = HiderConfig.Classes.Sprinter
		assert(sprinter.BurstSpeed == 29, "burst speed should be 29")
		assert(sprinter.BurstSeconds == 2, "burst duration should be 2s")
		assert(sprinter.BurstCooldown == 20, "burst cooldown should be 20s")
	end)

	h:Test("Tinkerer starts with two gadget charges", function()
		assert(
			HiderConfig.Classes.Tinkerer.GadgetCharges == 2,
			"Tinkerer should start with 2 charges"
		)
	end)
end
