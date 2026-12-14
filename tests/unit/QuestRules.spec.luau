--!strict

return function(h: any)
	local QuestRules = require("../../src/ServerScriptService/Server/Systems/QuestRules")

	h:Test("quest claim requires target and unclaimed state", function()
		assert(not QuestRules.CanClaim(1, 2, false), "incomplete quest should not claim")
		assert(not QuestRules.CanClaim(2, 2, true), "already claimed quest should not claim")
		assert(QuestRules.CanClaim(2, 2, false), "complete unclaimed quest should claim")
	end)

	h:Test("one daily reroll is allowed and second is blocked", function()
		local daily = {
			SurviveRounds = { Progress = 0, Claimed = false, Rerolled = false },
			StunHunter = { Progress = 0, Claimed = false, Rerolled = false },
		}
		assert(QuestRules.CanReroll(daily.SurviveRounds, daily), "first reroll should pass")
		daily.SurviveRounds.Rerolled = true
		assert(not QuestRules.CanReroll(daily.StunHunter, daily), "second daily reroll should fail")
	end)
end
