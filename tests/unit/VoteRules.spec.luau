--!strict

return function(h: any)
	local VoteRules = require("../../src/ServerScriptService/Server/Systems/VoteRules")

	h:Test("one player can cast one vote", function()
		local rules = VoteRules.new()
		local player = {} :: any
		assert(
			rules:Cast(player, "BlackwoodManor", { BlackwoodManor = true }, {}),
			"first vote should pass"
		)
		assert(
			not rules:Cast(player, "AbandonedAsylum", { AbandonedAsylum = true }, {}),
			"second vote should fail"
		)
		assert(rules:GetTally().BlackwoodManor == 1, "tally should include one vote")
	end)

	h:Test("unknown maps cannot receive votes", function()
		local rules = VoteRules.new()
		local player = {} :: any
		assert(
			not rules:Cast(player, "Unknown", { BlackwoodManor = true }, {}),
			"unknown map should fail"
		)
	end)

	h:Test("highest tally wins", function()
		local rules = VoteRules.new()
		local playerA = {} :: any
		local playerB = {} :: any
		local allowed = { BlackwoodManor = true, AbandonedAsylum = true }
		assert(rules:Cast(playerA, "BlackwoodManor", allowed, {}), "A should vote")
		assert(rules:Cast(playerB, "BlackwoodManor", allowed, {}), "B should vote")
		assert(rules:Choose() == "BlackwoodManor", "highest tally should win")
	end)

	h:Test("reset clears player votes and tally", function()
		local rules = VoteRules.new()
		local player = {} :: any
		rules:Cast(player, "BlackwoodManor", { BlackwoodManor = true }, {})
		rules:Reset()
		assert(not rules:HasVoted(player), "reset should clear voter state")
		assert(next(rules:GetTally()) == nil, "reset should clear tally")
	end)
end
