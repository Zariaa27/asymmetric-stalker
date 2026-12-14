--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)

local OnboardingService = Knit.CreateService({
	Name = "OnboardingService",
})

function OnboardingService:KnitStart()
	NetServer.On("Onboarding/Complete", function(player: Player, _payload: any)
		Knit.GetService("PlayerDataService"):CompleteTutorial(player)
	end)
end

return OnboardingService
