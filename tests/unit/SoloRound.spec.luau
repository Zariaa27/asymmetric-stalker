--!strict

return function(h: any)
	local RoundConfig = require("../../src/ReplicatedStorage/Shared/Config/RoundConfig")
	local StateMachine = require("../../src/ReplicatedStorage/Shared/Util/StateMachine")
	local RoundDirector = require("../../src/ServerScriptService/Server/Systems/RoundDirector")

	h:Test("single human can start solo round without changing roster count", function()
		local now = 0
		local director = RoundDirector.new({
			Config = {
				MinPlayers = 4,
				CanStart = function(playerCount: number): boolean
					return playerCount >= 4 or playerCount == 1
				end,
				Durations = RoundConfig.Durations :: { [string]: number },
				NextState = RoundConfig.NextState :: { [string]: string },
				Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
				HuntDuration = RoundConfig.HuntDuration,
			},
			StateMachine = StateMachine,
			Clock = function(): number
				return now
			end,
		})

		director:SetPlayerCount(1)
		assert(director:Update(now), "solo player should start intermission")
		assert(director:GetSnapshot(now).PlayerCount == 1, "solo roster count must remain one")
		now = 25
		assert(director:Update(now), "solo player should load map after intermission")
		assert(
			director:GetState() == "LoadingMap",
			"solo flow should preserve standard round phases"
		)
		assert(RoundConfig.HuntDuration(1) == 180, "solo hunt should use the minimum 180s duration")
	end)
end
