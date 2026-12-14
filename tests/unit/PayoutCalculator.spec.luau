--!strict

return function(h: any)
	local EconomyConfig = require("../../src/ReplicatedStorage/Shared/Config/EconomyConfig")
	local PayoutCalculator =
		require("../../src/ServerScriptService/Server/Systems/PayoutCalculator")

	local function context(overrides: { [string]: any }): PayoutCalculator.PayoutContext
		local value: PayoutCalculator.PayoutContext = {
			Participation = false,
			SurvivalSeconds = 0,
			Escape = false,
			Stun = 0,
			DecoyBait = 0,
			HunterEliminations = 0,
			HunterSweep = false,
			FirstWinOfDay = false,
			Mvp = false,
			LobbyPlayerCount = 12,
			EscapeStreak = 0,
			VIP = false,
			ServerTwoX = false,
		}
		value.Participation = overrides.Participation == true
		value.SurvivalSeconds = if type(overrides.SurvivalSeconds) == "number"
			then overrides.SurvivalSeconds
			else 0
		value.Escape = overrides.Escape == true
		value.Stun = if type(overrides.Stun) == "number" then overrides.Stun else 0
		value.DecoyBait = if type(overrides.DecoyBait) == "number" then overrides.DecoyBait else 0
		value.HunterEliminations = if type(overrides.HunterEliminations) == "number"
			then overrides.HunterEliminations
			else 0
		value.HunterSweep = overrides.HunterSweep == true
		value.FirstWinOfDay = overrides.FirstWinOfDay == true
		value.Mvp = overrides.Mvp == true
		value.LobbyPlayerCount = if type(overrides.LobbyPlayerCount) == "number"
			then overrides.LobbyPlayerCount
			else 12
		value.EscapeStreak = if type(overrides.EscapeStreak) == "number"
			then overrides.EscapeStreak
			else 0
		value.VIP = overrides.VIP == true
		value.ServerTwoX = overrides.ServerTwoX == true
		return value
	end

	h:Test("participation payout uses lobby and streak multipliers", function()
		local payout = PayoutCalculator.Calculate(context({ Participation = true }), EconomyConfig)
		assert(payout == 11, "12-player participation should pay 11 at 1.15 multiplier")
	end)

	h:Test("escape payout includes escape and lobby multiplier", function()
		local payout = PayoutCalculator.Calculate(
			context({ Participation = true, Escape = true }),
			EconomyConfig
		)
		assert(payout == 103, "6-player-free 12-player payout should be 103")
	end)

	h:Test("VIP and server 2x stack without changing stat advantages", function()
		local payout = PayoutCalculator.Calculate(
			context({ Participation = true, VIP = true, ServerTwoX = true }),
			EconomyConfig
		)
		assert(payout == 26, "VIP and server 2x should multiply coin payout")
	end)

	h:Test("full GDD payout sources are additive", function()
		local payout = PayoutCalculator.Calculate(
			context({
				Participation = true,
				SurvivalSeconds = 180,
				Escape = true,
				Stun = 1,
				DecoyBait = 1,
				HunterEliminations = 2,
				HunterSweep = true,
				FirstWinOfDay = true,
				Mvp = true,
				LobbyPlayerCount = 12,
				EscapeStreak = 10,
			}),
			EconomyConfig
		)
		assert(payout > 300, "full payout should exceed 300 coins")
	end)

	h:Test("negative elimination counts cannot remove coins", function()
		local payout = PayoutCalculator.Calculate(
			context({ Participation = true, HunterEliminations = -5 }),
			EconomyConfig
		)
		assert(payout == 11, "negative eliminations must be clamped")
	end)
end
