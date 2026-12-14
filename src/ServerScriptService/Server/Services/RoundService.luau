--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RoundConfig = require(ReplicatedStorage.Shared.Config.RoundConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)
local StateMachine = require(ReplicatedStorage.Shared.Util.StateMachine)
local RoundDirector = require(script.Parent.Parent.Systems.RoundDirector)

local RoundService = Knit.CreateService({
	Name = "RoundService",
})

RoundService.StateChanged = Knit.CreateSignal()

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

function RoundService:KnitInit()
	self._trove = Trove.new()
	self._playerCount = #Players:GetPlayers()
	self._schedulerCancel = nil :: (() -> ())?
	self._director = RoundDirector.new({
		Config = {
			MinPlayers = GameConfig.MinPlayersToStart,
			Durations = RoundConfig.Durations :: { [string]: number },
			NextState = RoundConfig.NextState :: { [string]: string },
			Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
			HuntDuration = RoundConfig.HuntDuration,
		},
		StateMachine = StateMachine,
		Clock = serverNow,
		OnStateChanged = function(snapshot: any)
			self:_Broadcast(snapshot)
		end,
	})
end

function RoundService:_Broadcast(snapshot: any)
	self.StateChanged:Fire(snapshot)
	NetServer.FireAll("Round/State", snapshot)
end

function RoundService:KnitStart()
	self._trove:Add(Players.PlayerAdded:Connect(function()
		self._playerCount += 1
	end))
	self._trove:Add(Players.PlayerRemoving:Connect(function()
		self._playerCount = math.max(0, self._playerCount - 1)
	end))
	self._playerCount = #Players:GetPlayers()

	self:_Broadcast(self._director:GetSnapshot(serverNow()))

	local scheduler = Scheduler.GetShared()
	self._schedulerCancel = scheduler:Add("RoundService", function()
		local now = serverNow()
		self._director:SetPlayerCount(self._playerCount)
		self._director:Update(now)
	end, 10)
	scheduler:Start()
end

function RoundService:KnitStop()
	local cancel = self._schedulerCancel
	if cancel ~= nil then
		cancel()
	end
	self._trove:Clean()
end

function RoundService:GetState(): string
	return self._director:GetState()
end

function RoundService:GetSnapshot(): any
	return self._director:GetSnapshot(serverNow())
end

function RoundService:GetLog(): { any }
	return self._director:GetLog()
end

return RoundService
