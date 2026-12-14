--!strict

return function(h: any)
	local PityMeter = require("../../src/ServerScriptService/Server/Systems/PityMeter")

	h:Test("pity chance rises with missed rounds", function()
		local first = PityMeter.Chance(0, false, false)
		local sixth = PityMeter.Chance(6, false, false)
		assert(sixth > first, "six missed rounds should raise chance")
	end)

	h:Test("volunteer adds hunter weight", function()
		local base = PityMeter.Weight(2, false)
		local volunteered = PityMeter.Weight(2, true)
		assert(volunteered == base + 2.5, "volunteer should add 2.5 weight")
	end)

	h:Test("pity chance is clamped from 0 to 100", function()
		assert(PityMeter.Chance(-5, false, false) >= 0, "chance should not go negative")
		assert(PityMeter.Chance(100, true, true) <= 100, "chance should not exceed 100")
	end)
end
