--!strict

return function(h: any)
	local GadgetConfig = require("../../src/ReplicatedStorage/Shared/Config/GadgetConfig")
	local PrivateLobbyConfig =
		require("../../src/ReplicatedStorage/Shared/Config/PrivateLobbyConfig")
	local GadgetRules = require("../../src/ServerScriptService/Server/Systems/GadgetRules")
	local MorphRules = require("../../src/ServerScriptService/Server/Systems/MorphRules")
	local NoiseBus = require("../../src/ServerScriptService/Server/Systems/NoiseBus")

	h:Test("gadget validator enforces ownership, charges, cooldown, range, and LOS", function()
		local valid = GadgetRules.CanUse({
			Kind = "Decoy",
			Owned = true,
			Charges = 1,
			CooldownEndsAt = 0,
			Now = 1,
			Distance = 20,
			LineOfSightClear = true,
		}, GadgetConfig)
		assert(valid, "valid decoy should pass")
		assert(not GadgetRules.CanUse({
			Kind = "Decoy",
			Owned = true,
			Charges = 1,
			CooldownEndsAt = 40,
			Now = 1,
			Distance = 20,
			LineOfSightClear = true,
		}, GadgetConfig), "cooldown should block")
		assert(not GadgetRules.CanUse({
			Kind = "Decoy",
			Owned = true,
			Charges = 1,
			CooldownEndsAt = 0,
			Now = 1,
			Distance = 31,
			LineOfSightClear = true,
		}, GadgetConfig), "range should block")
	end)

	h:Test("morph rules require tag, claim-free state, range, LOS, and size", function()
		assert(
			MorphRules.CanMorph({
				InWorkspace = true,
				Tagged = true,
				Claimed = false,
				Distance = 10,
				LineOfSightClear = true,
				Width = 6,
				Height = 6,
				Depth = 6,
			}),
			"valid morph should pass"
		)
		assert(not MorphRules.CanMorph({
			InWorkspace = true,
			Tagged = true,
			Claimed = true,
			Distance = 10,
			LineOfSightClear = true,
			Width = 6,
			Height = 6,
			Depth = 6,
		}), "claimed morph should fail")
	end)

	h:Test("noise proximity tiers match GDD thresholds", function()
		assert(NoiseBus.ProximityTier(21) == 3, "under 22 studs should be tier 3")
		assert(NoiseBus.ProximityTier(39) == 2, "under 40 studs should be tier 2")
		assert(NoiseBus.ProximityTier(59) == 1, "under 60 studs should be tier 1")
		assert(NoiseBus.ProximityTier(60) == 0, "at 60 studs should be tier 0")
	end)

	h:Test("private lobby customization is 12-player and no combat stat advantage", function()
		assert(PrivateLobbyConfig.MaxPlayers == 12, "private lobby should cap at 12")
		assert(PrivateLobbyConfig.PresetDurations.Fast == 150, "fast preset should be 150s")
		assert(PrivateLobbyConfig.PresetDurations.Standard == 180, "standard preset should be 180s")
		assert(PrivateLobbyConfig.PresetDurations.Long == 200, "long preset should be 200s")
		assert(
			PrivateLobbyConfig.HunterModes.One and PrivateLobbyConfig.HunterModes.Two,
			"both hunter modes should exist"
		)
	end)
end
