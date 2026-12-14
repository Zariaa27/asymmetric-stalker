--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)

local SettingsService = Knit.CreateService({
	Name = "SettingsService",
})

function SettingsService:KnitStart()
	local playerData = Knit.GetService("PlayerDataService")
	NetServer.On("Settings/Update", function(player: Player, payload: any)
		if type(payload) == "table" then
			playerData:UpdateSettings(player, payload)
		end
	end)
end

return SettingsService
