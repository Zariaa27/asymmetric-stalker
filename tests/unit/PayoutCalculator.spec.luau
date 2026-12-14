--!strict

return function(h: any)
	local EconomyConfig = require("../../src/ReplicatedStorage/Shared/Config/EconomyConfig")
	local PayoutCalculator =
		require("../../src/ServerScriptService/Server/Systems/PayoutCalculator")

	h:Test("participation payout is 10 coins", function()
		local payout = PayoutCalculator.Calculate({
			Participation = true,
			Escape = false,
			HunterEliminations = 0,
			HunterSweep = false,
			Mvp = false,
		}, EconomyConfig)
		assert(payout == 10, "participation should pay 10 coins")
	end)

	h:Test("escape payout stacks participation", function()
		local payout = PayoutCalculator.Calculate({
			Participation = true,
			Escape = true,
			HunterEliminations = 0,
			HunterSweep = false,
			Mvp = false,
		}, EconomyConfig)
		assert(payout == 40, "escape should add 30 to participation")
	end)

	h:Test("hunter elimination and sweep bonuses stack", function()
		local payout = PayoutCalculator.Calculate({
			Participation = true,
			Escape = false,
			HunterEliminations = 2,
			HunterSweep = true,
			Mvp = true,
		}, EconomyConfig)
		assert(payout == 140, "payout should include elimination, sweep, MVP, and participation")
	end)

	h:Test("negative elimination counts cannot remove coins", function()
		local payout = PayoutCalculator.Calculate({
			Participation = true,
			Escape = false,
			HunterEliminations = -5,
			HunterSweep = false,
			Mvp = false,
		}, EconomyConfig)
		assert(payout == 10, "negative eliminations must be clamped")
	end)
end
