--!strict

return function(h: any)
	local HunterReassignment =
		require("../../src/ServerScriptService/Server/Systems/HunterReassignment")
	local SpectatorFollow = require("../../src/ServerScriptService/Server/Systems/SpectatorFollow")

	h:Test("two hunters activate at ten players", function()
		assert(HunterReassignment.IsTwoHunterLobby(10), "10 players should enable 2 hunters")
		assert(not HunterReassignment.IsTwoHunterLobby(9), "9 players should keep 1 hunter")
	end)

	h:Test("replacement picks highest-pity living hider", function()
		local replacement = HunterReassignment.SelectReplacement({
			{ UserId = 1, MissedHunterRounds = 2, Alive = true, Spectator = false },
			{ UserId = 2, MissedHunterRounds = 5, Alive = true, Spectator = false },
			{ UserId = 3, MissedHunterRounds = 6, Alive = false, Spectator = false },
		})
		assert(
			replacement ~= nil and replacement.UserId == 2,
			"highest-pity living hider should replace"
		)
	end)

	h:Test("grace periods match prep and hunt rules", function()
		assert(HunterReassignment.GraceSeconds("PrepPhase") == 10, "prep grace should be 10s")
		assert(HunterReassignment.GraceSeconds("HuntPhase") == 20, "hunt grace should be 20s")
		assert(
			HunterReassignment.GraceSeconds("RoleReveal") == 0,
			"outside hunt should have no grace"
		)
	end)

	h:Test("spectator follow selects and cycles living targets", function()
		assert(
			SpectatorFollow.SelectTarget(5, { 10, 20, 30 }) == 30,
			"spectator should select deterministic target"
		)
		assert(
			SpectatorFollow.NextTarget(20, { 10, 20, 30 }) == 30,
			"spectator should cycle forward"
		)
		assert(SpectatorFollow.NextTarget(nil, {}) == nil, "no living target should remain nil")
	end)
end
