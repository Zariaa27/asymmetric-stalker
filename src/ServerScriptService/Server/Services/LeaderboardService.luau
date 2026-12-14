--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local LeaderboardRules = require(script.Parent.Parent.Systems.LeaderboardRules)

local LeaderboardService = Knit.CreateService({
	Name = "LeaderboardService",
})

function LeaderboardService:KnitInit()
	self._scores = {} :: { [string]: number }
end

function LeaderboardService:KnitStart()
	NetServer.On("Leaderboard/Request", function(player: Player, _payload: any)
		NetServer.Fire(player, "Notify", {
			kind = "leaderboard",
			text = "Weekly leaderboard ready",
		})
	end)
end

function LeaderboardService:SetScore(userId: number, value: number)
	if value ~= value or value == math.huge or value == -math.huge then
		return false
	end
	self._scores[tostring(userId)] = math.max(0, math.floor(value))
	return true
end

function LeaderboardService:GetTop(): { { Id: string, Value: number } }
	return LeaderboardRules.Sort(self._scores)
end

return LeaderboardService
