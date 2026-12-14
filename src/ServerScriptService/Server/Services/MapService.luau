--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local MapCatalog = require(ServerStorage.Maps.MapCatalog)
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local HideSpotConfig = require(ReplicatedStorage.Shared.Config.HideSpotConfig)
local LobbyBuilder = require(script.Parent.Parent.Systems.LobbyBuilder)
local LobbyEnvironment = require(script.Parent.Parent.Systems.LobbyEnvironment)
local MapGeometry = require(script.Parent.Parent.Systems.MapGeometry)
local MapEnvironment = require(script.Parent.Parent.Systems.MapEnvironment)
local MapReadiness = require(script.Parent.Parent.Systems.MapReadiness)
local OutOfBoundsRecovery = require(script.Parent.Parent.Systems.OutOfBoundsRecovery)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)

local MapService = Knit.CreateService({
	Name = "MapService",
})

MapService.MapChanged = Signal.new()
MapService.MapUnloading = Signal.new()

function MapService:KnitInit()
	local trove = Trove.new()
	self._trove = trove
	self._mapTrove = nil :: any
	self._activeMap = nil :: Model?
	self._activeDef = nil :: any
	self._recovery = OutOfBoundsRecovery.new()
	self._cancelSweep = nil :: (() -> ())?
	self._geometry = MapGeometry.new()
end

function MapService:KnitStart()
	local scheduler = Scheduler.GetShared()
	local elapsed = 0
	self._cancelSweep = scheduler:Add("MapService.OOB", function(dt: number)
		elapsed += dt
		if elapsed < MapConfig.OobSweepSeconds then
			return
		end
		elapsed = 0
		self:_SweepOutOfBounds()
	end, 20)
	scheduler:Start()

	LobbyBuilder.Build()
	if self._activeMap == nil then
		LobbyEnvironment.Apply()
	end

	self._trove:Add(Players.PlayerRemoving:Connect(function(player: Player)
		self._recovery.GracedAt[player] = nil
		self._recovery.Recoveries[player] = nil
	end))
end

function MapService:KnitStop()
	local cancel: (() -> ())? = self._cancelSweep
	if cancel ~= nil then
		(cancel :: () -> ())()
	end
	self._cancelSweep = nil
	local mapTrove: any = self._mapTrove
	if mapTrove ~= nil then
		(mapTrove :: any):Clean()
		self._mapTrove = nil
	end
	self._activeMap = nil
	self._activeDef = nil
	self._trove:Clean()
end

function MapService:GetCatalog(): any
	return MapCatalog
end

function MapService:GetActiveMap(): Model?
	return self._activeMap
end

function MapService:GetActiveDefinition(): any
	return self._activeDef
end

function MapService:GetHunterSpawn(): Vector3
	local definition = self._activeDef
	if definition == nil then
		return Vector3.new(0, 3, -24)
	end
	local point = definition.HunterSpawn
	return Vector3.new(point.X, point.Y, point.Z)
end

function MapService:GetSafeSpawn(player: Player?): Vector3
	if self._activeDef == nil then
		return Vector3.new(0, 3, 0)
	end
	local index = 1
	if player ~= nil then
		index = ((player.UserId % 12) + 1)
	end
	local point = self._activeDef.SpawnPoints[index]
	if point == nil then
		local hunter = self._activeDef.HunterSpawn
		return Vector3.new(hunter.X, hunter.Y, hunter.Z)
	end
	return Vector3.new(point.X, point.Y, point.Z)
end

function MapService:LoadMap(mapId: string): Model
	local definition = MapCatalog[mapId]
	assert(definition ~= nil, `Unknown map: {mapId}`)
	assert(definition.MaxPlayers == 12, `Map {mapId} must support 12 players`)

	self:UnloadMap()
	local mapTrove = Trove.new()
	self._mapTrove = mapTrove
	self._activeDef = definition

	local model = self._geometry:Build(definition, HideSpotConfig)
	model.Parent = Workspace
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	mapTrove:Add(model)
	LobbyBuilder.SetGameplayVisible(false)

	MapEnvironment.Apply(definition)
	mapTrove:Add(function()
		MapEnvironment.Clear()
	end)

	local audit = MapReadiness.Audit(model, definition, MapConfig)
	if not audit.Passed then
		warn(
			`[Map] audit rejected quality contract for {audit.MapId}: parts={audit.PartCount}, scripts={audit.UnauthorizedScriptCount}, unapproved noncollidable={audit.UnapprovedNonCollidableCount}, structural collision misses={audit.NonCollidableStructuralCount}, collisionGroup errors={audit.CollisionGroupMismatchCount}, exact duplicate geometry={audit.DuplicateGeometryCount}, shadow lights={audit.ShadowLightCount}`
		)
	end

	self._activeMap = model
	for _, player in Players:GetPlayers() do
		self._recovery.GracedAt[player] = nil
		self._recovery.Recoveries[player] = 0
	end

	self.MapChanged:Fire(definition.Id)
	return model
end

function MapService:UnloadMap()
	MapService.MapUnloading:Fire()
	local mapTrove: any = self._mapTrove
	if mapTrove ~= nil then
		(mapTrove :: any):Clean()
		self._mapTrove = nil
	end
	self._activeMap = nil
	self._activeDef = nil
	LobbyBuilder.SetGameplayVisible(true)
	LobbyEnvironment.Apply()
end

function MapService:_SweepOutOfBounds()
	local definition = self._activeDef
	if definition == nil then
		return
	end

	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or humanoid == nil or humanoid.Health <= 0 then
			continue
		end

		local safeSamples: { Vector3 } = {}
		local catalogSamples: any = definition.Bounds.SafeSamples
		if type(catalogSamples) == "table" then
			for _, point in catalogSamples :: { any } do
				table.insert(safeSamples, Vector3.new(point.X, point.Y, point.Z))
			end
		end
		local bounds: OutOfBoundsRecovery.Bounds = {
			Min = Vector3.new(
				definition.Bounds.Min.X,
				definition.Bounds.Min.Y,
				definition.Bounds.Min.Z
			),
			Max = Vector3.new(
				definition.Bounds.Max.X,
				definition.Bounds.Max.Y,
				definition.Bounds.Max.Z
			),
			SafeSamples = if #safeSamples > 0 then safeSamples else nil,
		}

		if OutOfBoundsRecovery.Inside(root.Position, bounds) then
			OutOfBoundsRecovery.ClearGrace(self._recovery, player)
			continue
		end

		local graceStarted = OutOfBoundsRecovery.GetGrace(self._recovery, player)
		if graceStarted == nil then
			OutOfBoundsRecovery.MarkGrace(self._recovery, player, now)
			continue
		end
		if now - graceStarted < MapConfig.OobGraceSeconds then
			continue
		end

		local fallback = self:GetSafeSpawn(player)
		local target = OutOfBoundsRecovery.NearestSafe(root.Position, bounds, fallback)
		OutOfBoundsRecovery.Recover(player, target)
		OutOfBoundsRecovery.ClearGrace(self._recovery, player)
		OutOfBoundsRecovery.IncrementRecovery(self._recovery, player)
	end
end

function MapService:TeleportPlayerToSafeSpawn(player: Player)
	OutOfBoundsRecovery.Recover(player, self:GetSafeSpawn(player))
end

function MapService:GetRecoveryCount(player: Player): number
	return self._recovery.Recoveries[player] or 0
end

return MapService
