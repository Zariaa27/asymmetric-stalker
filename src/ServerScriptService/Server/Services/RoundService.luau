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
	self._modeService = nil :: any
	self._director = RoundDirector.new({
		Config = {
			MinPlayers = GameConfig.MinPlayersToStart,
			Durations = RoundConfig.Durations :: { [string]: number },
			NextState = RoundConfig.NextState :: { [string]: string },
			Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
			HuntDuration = RoundConfig.HuntDuration,
			CanStart = function(playerCount: number): boolean
				local modeService = self:_GetModeService()
				if modeService ~= nil then
					return modeService:CanStartRound(playerCount)
				end
				return false
			end,
		},
		StateMachine = StateMachine,
		Clock = serverNow,
		OnStateChanged = function(snapshot: any)
			self:_Broadcast(snapshot)
			if snapshot.State == "Intermission" then
				self:_OpenVote()
			elseif snapshot.State == "LoadingMap" then
				pcall(function()
					Knit.GetService("CombatService"):ResetForRound()
				end)
				pcall(function()
					Knit.GetService("HideSpotService"):ResetAll()
				end)
				self:_LoadMap()
			elseif snapshot.State == "RoleReveal" then
				self:_AssignRoles()
			elseif snapshot.State == "HuntPhase" then
				self:_StartSoloStalker()
			elseif snapshot.State == "RoundOver" then
				pcall(function()
					Knit.GetService("SoloModeService"):Stop()
				end)
				pcall(function()
					Knit.GetService("HideSpotService"):ResetAll()
				end)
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

function RoundService:_GetModeService(): any
	local cached = self._modeService
	if cached ~= nil then
		return cached
	end
	local ok, service = pcall(function()
		return Knit.GetService("ModeService")
	end)
	if ok then
		self._modeService = service
		return service
	end
	return nil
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

function RoundService:_StartSoloStalker()
	if self:_GetModeService() == nil then
		return
	end
	local modeService = self:_GetModeService()
	if modeService:GetMode() ~= "Solo" then
		return
	end
	local players = Players:GetPlayers()
	if #players ~= 1 then
		return
	end
	pcall(function()
		Knit.GetService("SoloModeService"):Start(players[1])
	end)
end

function RoundService:_AssignRoles()
	local players = Players:GetPlayers()
	local modeService = self:_GetModeService()
	local mode = if modeService ~= nil then modeService:GetMode() else "Waiting"
	if mode == "Waiting" then
		warn("[Round] mode gate was not satisfied at role reveal")
		return
	end
	if mode == "Solo" and #players == 1 and GameConfig.SoloModeEnabled then
		Knit.GetService("RoleService"):AssignSolo(players[1])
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

	local modeService = self:_GetModeService()
	if modeService ~= nil then
		self._trove:Add(modeService.Changed:Connect(function()
			self._playerCount = #Players:GetPlayers()
			if self._director:GetState() == "WaitingForPlayers" then
				self._director:Update(serverNow())
			end
		end))
	end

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

function RoundService:RequestModeStart(): boolean
	if self._director:GetState() ~= "WaitingForPlayers" then
		return false
	end
	self._playerCount = #Players:GetPlayers()
	self._director:SetPlayerCount(self._playerCount)
	return self._director:Update(serverNow())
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
