--!strict

return function(h: any)
	local MovementAudit = require("../../src/ServerScriptService/Server/Systems/MovementAudit")
	local AnalyticsEvents = require("../../src/ServerScriptService/Server/Systems/AnalyticsEvents")

	h:Test("normal displacement stays under speed audit limit", function()
		local player = {} :: any
		assert(not MovementAudit.IsImpossible({
			Player = player,
			Position = { X = 10, Y = 0, Z = 0 },
			Elapsed = 3,
			MaxSpeed = 24,
		}, { X = 0, Y = 0, Z = 0 }), "72-stud window should allow normal displacement")
	end)

	h:Test("teleport displacement adds a strike and fourth kicks", function()
		assert(MovementAudit.Strike(0).StrikeCount == 1, "first strike should be 1")
		assert(MovementAudit.Strike(2).StrikeCount == 3, "third strike should be 3")
		assert(MovementAudit.Strike(3).Kick, "fourth strike should kick")
	end)

	h:Test("round analytics events are versioned", function()
		local event = AnalyticsEvents.RoundState(7, "HuntPhase", 12)
		assert(event.name == "round_state_changed", "round event name should match")
		assert(event.version == 1, "event should be version 1")
		assert(event.payload.roundId == 7, "round id should be retained")
	end)

	h:Test("join funnel event is versioned", function()
		local event = AnalyticsEvents.JoinToRound(123, true)
		assert(event.name == "join_to_round", "join event name should match")
		assert(event.payload.firstRound == true, "first round should be marked")
	end)
end
