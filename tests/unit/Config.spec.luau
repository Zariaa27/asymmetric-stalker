--!strict

return function(h: any)
	local GameConfig = require("../../src/ReplicatedStorage/Shared/Config/GameConfig")
	local RoundConfig = require("../../src/ReplicatedStorage/Shared/Config/RoundConfig")

	h:Test("game config exposes the server roster limits", function()
		assert(GameConfig.MinPlayersToStart == 4, "MinPlayersToStart should be 4")
		assert(GameConfig.MaxPlayers == 12, "MaxPlayers should be 12")
		assert(table.isfrozen(GameConfig), "GameConfig should be frozen")
	end)

	h:Test("game config version is a string", function()
		assert(type(GameConfig.Version) == "string", "Version should be a string")
	end)

	h:Test("round config matches the GDD phase timings", function()
		assert(RoundConfig.IntermissionSeconds == 25, "Intermission should be 25s")
		assert(RoundConfig.LoadingMapSeconds == 4, "LoadingMap should be 4s")
		assert(RoundConfig.RoleRevealSeconds == 5, "RoleReveal should be 5s")
		assert(RoundConfig.PrepPhaseSeconds == 30, "PrepPhase should be 30s")
		assert(RoundConfig.RoundOverSeconds == 9, "RoundOver should be 9s")
		assert(RoundConfig.HuntBaseSeconds == 180, "Hunt base should be 180s")
		assert(RoundConfig.HuntMaxSeconds == 200, "Hunt max should be 200s")
		assert(table.isfrozen(RoundConfig), "RoundConfig should be frozen")
	end)

	h:Test("hunt duration scales from 8 to 12 players and caps at 200s", function()
		assert(RoundConfig.HuntDuration(4) == 180, "4 players should use the 180s base")
		assert(RoundConfig.HuntDuration(6) == 180, "6 players should use the 180s base")
		assert(RoundConfig.HuntDuration(8) == 180, "8 players should use the 180s base")
		assert(RoundConfig.HuntDuration(10) == 190, "10 players should add 10s")
		assert(RoundConfig.HuntDuration(12) == 200, "12 players should hit the 200s cap")
		assert(RoundConfig.HuntDuration(20) == 200, "large lobbies should clamp to 200s")
	end)

	h:Test("round config has a guarded transition for every normal phase", function()
		local transitions: any = RoundConfig.Transitions
		for _, state in RoundConfig.PhaseOrder do
			if state ~= "Cleanup" then
				assert(transitions[state] ~= nil, `missing transitions for {state}`)
			end
		end
		assert(transitions.Cleanup.WaitingForPlayers, "Cleanup should return to lobby")
	end)
end
