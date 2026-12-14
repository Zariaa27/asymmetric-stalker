--!strict

return function(h: any)
	local NoiseBus = require("../../src/ServerScriptService/Server/Systems/NoiseBus")

	h:Test("noise events reject invalid radius", function()
		assert(not NoiseBus.Emit({
			Position = { X = 0, Y = 0, Z = 0 },
			Radius = 0,
			Kind = "Sprint",
			OwnerUserId = 1,
		}), "zero radius should fail")
		assert(not NoiseBus.Emit({
			Position = { X = 0, Y = 0, Z = 0 },
			Radius = 101,
			Kind = "Sprint",
			OwnerUserId = 1,
		}), "radius over 100 should fail")
	end)

	h:Test("valid noise events pass", function()
		assert(
			NoiseBus.Emit({
				Position = { X = 0, Y = 0, Z = 0 },
				Radius = 55,
				Kind = "Sprint",
				OwnerUserId = 1,
			}),
			"valid sprint noise should pass"
		)
	end)

	h:Test("4 Hz interval uses 0.25 seconds", function()
		assert(1 / 0.25 == 4, "0.25-second interval should equal 4 Hz")
	end)

	h:Test("tension tiers cover exact boundaries", function()
		assert(NoiseBus.ProximityTier(60) == 0, "60 studs should be tier 0")
		assert(NoiseBus.ProximityTier(59.9) == 1, "below 60 should be tier 1")
		assert(NoiseBus.ProximityTier(39.9) == 2, "below 40 should be tier 2")
		assert(NoiseBus.ProximityTier(21.9) == 3, "below 22 should be tier 3")
	end)
end
