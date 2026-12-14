--!strict

-- M2-01 hider class tuning. Movement and abilities remain server-applied.
local HiderConfig = table.freeze({
	Classes = table.freeze({
		Mimic = table.freeze({
			WalkSpeed = 24,
			Stamina = 130,
			Passive = "Morph",
			MorphRange = 14,
			MorphCooldown = 18,
		}),
		Sprinter = table.freeze({
			WalkSpeed = 24,
			Stamina = 130,
			Passive = "SilentLandings",
			BurstSpeed = 29,
			BurstSeconds = 2,
			BurstCooldown = 20,
		}),
		Tinkerer = table.freeze({
			WalkSpeed = 24,
			Stamina = 130,
			Passive = "ExtraGadgetCharge",
			GadgetCharges = 2,
			PlacementSpeedMultiplier = 1.4,
		}),
	}),
})

return HiderConfig
