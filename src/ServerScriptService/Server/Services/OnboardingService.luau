--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)

local OnboardingService = Knit.CreateService({
	Name = "OnboardingService",
})

function OnboardingService:KnitStart()
	NetServer.On("Notify", function(player: Player, payload: any)
		if type(payload) == "table" and payload.kind == "tutorial_complete" then
			Knit.GetService("PlayerDataService"):CompleteTutorial(player)
		end
	end)
end

return OnboardingService
