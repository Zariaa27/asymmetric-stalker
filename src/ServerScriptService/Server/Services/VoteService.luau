--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local MapCatalog = require(ServerStorage.Maps.MapCatalog)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local VoteRules = require(script.Parent.Parent.Systems.VoteRules)

local VoteService = Knit.CreateService({
	Name = "VoteService",
})

VoteService.VoteUpdated = Signal.new()

function VoteService:KnitInit()
	self._trove = Trove.new()
	self._rules = VoteRules.new()
	self._active = false
	self._leastPlayed = {} :: { [string]: number }
end

function VoteService:KnitStart()
	NetServer.On("Round/Vote", function(player: Player, payload: any)
		if not self._active or type(payload) ~= "table" or type(payload.mapId) ~= "string" then
			return
		end
		if self:_Cast(player, payload.mapId) then
			NetServer.FireAll("Round/VoteUpdate", { tally = self._rules:GetTally() })
			self.VoteUpdated:Fire(self._rules:GetTally())
		end
	end)
end

function VoteService:KnitStop()
	self._trove:Clean()
end

function VoteService:Open()
	self._active = true
	self._rules:Reset()
	local allowed = {}
	for mapId, _ in MapCatalog do
		allowed[mapId] = true
	end
	self._allowed = allowed
	NetServer.FireAll("Round/VoteUpdate", { tally = {} })
end

function VoteService:Close(): string
	self._active = false
	local selected = self._rules:Choose(self._leastPlayed, math.random)
	if selected == "" then
		local least = math.huge
		for mapId, _ in MapCatalog do
			local played = self._leastPlayed[mapId] or 0
			if played < least then
				least = played
				selected = mapId
			end
		end
	end
	if selected ~= "" then
		self._leastPlayed[selected] = (self._leastPlayed[selected] or 0) + 1
	end
	return selected
end

function VoteService:_Cast(player: Player, mapId: string): boolean
	return self._rules:Cast(player, mapId, self._allowed or {}, self._leastPlayed)
end

function VoteService:GetTally(): { [string]: number }
	return self._rules:GetTally()
end

return VoteService
