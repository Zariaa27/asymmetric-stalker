--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RoundConfig = require(ReplicatedStorage.Shared.Config.RoundConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)
local StateMachine = require(ReplicatedStorage.Shared.Util.StateMachine)
local RoundDirector = require(script.Parent.Parent.Systems.RoundDirector)

local RoundService = Knit.CreateService({
	Name = "RoundService",
})

RoundService.StateChanged = Signal.new()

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
			CanStart = function(playerCount: number): boolean
				return playerCount >= GameConfig.MinPlayersToStart
					or (GameConfig.SoloModeEnabled and playerCount == 1)
			end,
		},
		StateMachine = StateMachine,
		Clock = serverNow,
		OnStateChanged = function(snapshot: any)
			self:_Broadcast(snapshot)
			if snapshot.State == "Intermission" then
				self:_OpenVote()
			elseif snapshot.State == "LoadingMap" then
				self:_LoadMap()
			elseif snapshot.State == "RoleReveal" then
				self:_AssignRoles()
			elseif snapshot.State == "RoundOver" then
				NetServer.FireAll("Round/Results", {
					outcome = "Round Over",
					rows = {},
					mvp = nil,
				})
			elseif snapshot.State == "Cleanup" then
				self:_CleanupMap()
			end
		end,
	})
end

function RoundService:_Broadcast(snapshot: any)
	self.StateChanged:Fire(snapshot)
	NetServer.FireAll("Round/State", snapshot)
end

function RoundService:_OpenVote()
	pcall(function()
		local voteService = Knit.GetService("VoteService")
		voteService:Open()
	end)
end

function RoundService:_CloseVote(): string
	local selected = ""
	pcall(function()
		selected = Knit.GetService("VoteService"):Close()
	end)
	return selected
end

function RoundService:_LoadMap()
	local ok, mapService = pcall(function()
		return Knit.GetService("MapService")
	end)
	if not ok then
		warn("[Round] MapService unavailable")
		return
	end
	local mapId = self:_CloseVote()
	if mapId == "" then
		mapId = "BlackwoodManor"
	end
	mapService:LoadMap(mapId)
	for _, player in Players:GetPlayers() do
		mapService:TeleportPlayerToSafeSpawn(player)
	end
end

function RoundService:_CleanupMap()
	pcall(function()
		Knit.GetService("SoloModeService"):Stop()
	end)
	local ok, mapService = pcall(function()
		return Knit.GetService("MapService")
	end)
	if ok then
		mapService:UnloadMap()
	end
end

function RoundService:_AssignRoles()
	local players = Players:GetPlayers()
	if GameConfig.SoloModeEnabled and #players == 1 then
		Knit.GetService("RoleService"):AssignSolo(players[1])
		Knit.GetService("SoloModeService"):Start(players[1])
		return
	end

	local provider: any = nil
	local ok, result = pcall(function()
		return Knit.GetService("RoleService")
	end)
	if ok then
		provider = result
	end
	if provider == nil then
		warn("[Round] RoleService unavailable")
		return
	end

	local playerData = Knit.GetService("PlayerDataService")
	local candidates = {}
	for _, player in Players:GetPlayers() do
		local data = playerData:GetData(player)
		local pity = if type(data) == "table" and type(data.Pity) == "table" then data.Pity else {}
		table.insert(candidates, {
			Id = player.UserId,
			Pity = pity,
		})
	end

	local resultRoles = provider:Assign(candidates, self._director:GetRoundId())
	for _, player in Players:GetPlayers() do
		local isHunter = table.find(resultRoles.HunterIds, player.UserId) ~= nil
		playerData:RecordRoundRole(player, isHunter, self._director:GetRoundId())
	end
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

function RoundService:EndHunt(reason: string): boolean
	return self._director:EndHunt(reason, serverNow())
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
