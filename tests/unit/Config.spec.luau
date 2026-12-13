--!strict

return function(h: any)
	local GameConfig = require("../../src/ReplicatedStorage/Shared/Config/GameConfig")

	h:Test("game config exposes lobby and round timings", function()
		assert(GameConfig.MinPlayersToStart == 4, "MinPlayersToStart should be 4")
		assert(GameConfig.MaxPlayers == 12, "MaxPlayers should be 12")
		assert(GameConfig.HuntBaseSeconds == 180, "HuntBaseSeconds should be 180")
		assert(GameConfig.HuntMaxSeconds == 200, "HuntMaxSeconds should be 200")
		assert(table.isfrozen(GameConfig), "GameConfig should be frozen")
	end)

	h:Test("game config version is a string", function()
		assert(type(GameConfig.Version) == "string", "Version should be a string")
	end)
end
