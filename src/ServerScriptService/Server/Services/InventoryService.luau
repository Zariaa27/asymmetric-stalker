--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local InventoryRules = require(script.Parent.Parent.Systems.InventoryRules)

local InventoryService = Knit.CreateService({
	Name = "InventoryService",
})

function InventoryService:KnitStart()
	NetServer.On("Radio/Set", function(player: Player, payload: any)
		if type(payload) ~= "table" or type(payload.stationId) ~= "string" then
			return
		end
		local playerData = Knit.GetService("PlayerDataService")
		local data = playerData:GetData(player)
		if type(data) == "table" then
			InventoryRules.Equip(data, "RadioStations", payload.stationId)
		end
	end)
	NetServer.On("Emote/Play", function(player: Player, payload: any)
		if type(payload) ~= "table" or type(payload.emoteId) ~= "string" then
			return
		end
		local playerData = Knit.GetService("PlayerDataService")
		local data = playerData:GetData(player)
		if type(data) == "table" then
			InventoryRules.Equip(data, "Emotes", payload.emoteId)
		end
	end)
end

return InventoryService
