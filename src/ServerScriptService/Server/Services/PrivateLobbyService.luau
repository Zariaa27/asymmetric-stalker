--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local PrivateLobbyConfig = require(ReplicatedStorage.Shared.Config.PrivateLobbyConfig)

local PrivateLobbyService = Knit.CreateService({
	Name = "PrivateLobbyService",
})

function PrivateLobbyService:KnitInit()
	self._lobbies = {} :: { [Player]: { [string]: any } }
end

function PrivateLobbyService:KnitStart()
	NetServer.On("Lobby/CreatePrivate", function(player: Player, payload: any)
		self:Create(player, payload)
	end)
end

function PrivateLobbyService:Create(player: Player, options: any): { [string]: any }?
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	local ownsSupporter = type(data) == "table"
		and type(data.Monetization) == "table"
		and data.Monetization.OwnedPasses[PrivateLobbyConfig.SupporterPassId] == true
	if not ownsSupporter then
		return nil
	end

	if type(options) ~= "table" then
		options = {}
	end
	local durationName = if type(options.duration) == "string" then options.duration else "Standard"
	local duration = PrivateLobbyConfig.PresetDurations.Standard
	if durationName == "Fast" then
		duration = PrivateLobbyConfig.PresetDurations.Fast
	elseif durationName == "Long" then
		duration = PrivateLobbyConfig.PresetDurations.Long
	end
	local hunterMode = if type(options.hunterMode) == "string" then options.hunterMode else "One"
	if hunterMode ~= "One" and hunterMode ~= "Two" then
		hunterMode = "One"
	end
	local mapId = if type(options.mapId) == "string"
		then string.sub(options.mapId, 1, 32)
		else "BlackwoodManor"

	local lobby = {
		OwnerUserId = player.UserId,
		HunterMode = hunterMode,
		Duration = duration,
		MapId = mapId,
		MaxPlayers = PrivateLobbyConfig.MaxPlayers,
		Private = true,
	}
	self._lobbies[player] = lobby
	NetServer.Fire(player, "Notify", { kind = "success", text = "Private lobby created" })
	return lobby
end

function PrivateLobbyService:Get(player: Player): any
	return self._lobbies[player]
end

return PrivateLobbyService
