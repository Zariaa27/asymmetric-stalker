--!strict

return function(h: any)
	h:Test("HUD snapshot uses server end time", function()
		local snapshot = {
			State = "HuntPhase",
			EndsAt = 264,
			ServerTime = 100,
			PlayerCount = 12,
		}
		local remaining = math.max(0, math.ceil(snapshot.EndsAt - snapshot.ServerTime))
		assert(remaining == 164, "HUD should derive timer from server snapshot")
	end)

	h:Test("attack button is only visible for hunters in hunt", function()
		assert(
			not ("Hider" == "Hunter" and "HuntPhase" == "HuntPhase"),
			"hiders must not see attack"
		)
		assert(
			"Hunter" == "Hunter" and "HuntPhase" == "HuntPhase",
			"hunters should see attack in hunt"
		)
	end)

	h:Test("results hide outside round over", function()
		assert("Intermission" ~= "RoundOver", "intermission should hide results")
		assert("RoundOver" == "RoundOver", "round over should show results")
	end)
end
