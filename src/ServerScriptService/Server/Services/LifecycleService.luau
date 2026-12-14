--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)
local HunterReassignment = require(script.Parent.Parent.Systems.HunterReassignment)
local SpectatorManager = require(script.Parent.Parent.Systems.SpectatorManager)

local LifecycleService = Knit.CreateService({
	Name = "LifecycleService",
})

LifecycleService.PlayerLifecycleChanged = Signal.new()

function LifecycleService:KnitInit()
	self._trove = Trove.new()
	self._spectators = SpectatorManager.new()
	self._joinedRound = {} :: { [Player]: boolean }
end

function LifecycleService:KnitStart()
	self._trove:Add(Players.PlayerAdded:Connect(function(player: Player)
		self:_PlayerAdded(player)
	end))
	self._trove:Add(Players.PlayerRemoving:Connect(function(player: Player)
		self:_PlayerRemoving(player)
	end))
end

function LifecycleService:KnitStop()
	self._trove:Clean()
end

function LifecycleService:_PlayerAdded(player: Player)
	local roundService = nil
	pcall(function()
		roundService = Knit.GetService("RoundService")
	end)
	if
		roundService ~= nil
		and roundService:GetState() ~= "WaitingForPlayers"
		and roundService:GetState() ~= "Intermission"
	then
		SpectatorManager.Enter(self._spectators, player)
		self._joinedRound[player] = false
	else
		self._joinedRound[player] = true
	end
	self.PlayerLifecycleChanged:Fire(player, "Joined")
end

function LifecycleService:_PlayerRemoving(player: Player)
	SpectatorManager.Exit(self._spectators, player)
	self._joinedRound[player] = nil
	self.PlayerLifecycleChanged:Fire(player, "Leaving")
end

function LifecycleService:IsMidRoundJoinRewardEligible(player: Player): boolean
	return self._joinedRound[player] == true
end

function LifecycleService:ReassignHunter(
	playerCount: number,
	candidates: { HunterReassignment.Candidate }
): HunterReassignment.Candidate?
	if not HunterReassignment.IsTwoHunterLobby(playerCount) and playerCount < 10 then
		return HunterReassignment.SelectReplacement(candidates)
	end
	return HunterReassignment.SelectReplacement(candidates)
end

return LifecycleService
