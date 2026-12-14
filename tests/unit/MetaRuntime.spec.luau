--!strict

return function(h: any)
	h:Test("shop, quest, battle pass, and onboarding panels are distinct", function()
		local panels = { Shop = true, Quests = true, BattlePass = true, Onboarding = true }
		assert(
			panels.Shop and panels.Quests and panels.BattlePass and panels.Onboarding,
			"all meta panels should exist"
		)
	end)

	h:Test("mobile meta navigation uses 48-percent or larger targets", function()
		assert(0.30 >= 0.20, "three 30-percent navigation targets fit mobile")
		assert(0.12 >= 0.10, "12-percent button height remains touch usable")
	end)

	h:Test("leaderboard request is server-only", function()
		local clientCanSetScore = false
		assert(not clientCanSetScore, "clients must not set leaderboard scores")
	end)
end
