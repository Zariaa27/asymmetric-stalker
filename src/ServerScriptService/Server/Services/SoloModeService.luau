--!strict

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)
local SoloConfig = require(ReplicatedStorage.Shared.Config.SoloConfig)
local StalkerConfig = require(ReplicatedStorage.Shared.Config.StalkerConfig)
local NpcRigBuilder = require(script.Parent.Parent.Systems.NpcRigBuilder)
local SoloDetectionRules = require(script.Parent.Parent.Systems.SoloDetectionRules)

local SoloModeService = Knit.CreateService({
	Name = "SoloModeService",
})

function SoloModeService:KnitInit()
	self._serviceTrove = Trove.new()
	self._aiTrove = nil :: any
	self._cancel = nil :: (() -> ())?
	self._player = nil :: Player?
	self._npc = nil :: Model?
	self._pathThread = nil :: thread?
	self._pathBusy = false
	self._detectElapsed = 0
	self._pathElapsed = 0
	self._attackAt = 0
	self._lastSeen = nil :: Vector3?
	self._memoryExpires = 0
	self._runtimeClock = { Now = 0 }
	self._hideService = nil :: any
end

function SoloModeService:KnitStart()
	local scheduler = Scheduler.GetShared()
	self._cancel = scheduler:Add("SoloModeService", function(dt: number)
		self:_Step(dt)
	end, 50)
	scheduler:Start()
end

function SoloModeService:KnitStop()
	local cancel: (() -> ())? = self._cancel
	if cancel ~= nil then
		(cancel :: () -> ())()
	end
	self._cancel = nil
	self:Stop()
	self._serviceTrove:Clean()
end

function SoloModeService:Start(player: Player)
	self:Stop()
	local mapService = Knit.GetService("MapService")
	if mapService:GetActiveMap() == nil or mapService:GetActiveDefinition() == nil then
		return
	end
	local roundService = Knit.GetService("RoundService")
	if roundService:GetState() ~= "HuntPhase" then
		return
	end
	local spawnPosition = mapService:GetHunterSpawn()
	local aiTrove = Trove.new()
	self._aiTrove = aiTrove
	local npc = NpcRigBuilder.Build(Workspace, CFrame.new(spawnPosition + Vector3.new(0, 3, 0)))
	aiTrove:Add(npc)
	for _, existing in Workspace:GetChildren() do
		if
			existing:IsA("Model")
			and existing:GetAttribute("IsSoloNpc") == true
			and existing ~= npc
		then
			existing:Destroy()
		end
	end
	self._player = player
	self._npc = npc
	self._pathBusy = false
	self._detectElapsed = 0
	self._pathElapsed = 0
	self._attackAt = 0
	self._lastSeen = nil
	self._memoryExpires = 0
	local runtimeClock: any = self._runtimeClock
	runtimeClock.Now = os.clock()
end

function SoloModeService:Stop()
	local aiTrove: any = self._aiTrove
	if aiTrove ~= nil then
		aiTrove:Clean()
	end
	local pathThread: thread? = self._pathThread
	if pathThread ~= nil and coroutine.status(pathThread) ~= "dead" then
		pcall(task.cancel, pathThread)
	end
	self._aiTrove = nil
	self._player = nil
	self._npc = nil
	self._pathThread = nil
	self._pathBusy = false
	self._lastSeen = nil
end

function SoloModeService:_CanSeeTarget(
	npcRoot: BasePart,
	targetRoot: BasePart,
	npc: Model,
	character: Model
): boolean
	local direction = targetRoot.Position - npcRoot.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { npc }
	local result = Workspace:Raycast(npcRoot.Position, direction, params)
	return result == nil or result.Instance:IsDescendantOf(character)
end

function SoloModeService:_StartPath(target: Vector3)
	if self._pathBusy then
		return
	end
	local npc = self._npc
	if npc == nil then
		return
	end
	local root = npc:FindFirstChild("HumanoidRootPart")
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or humanoid == nil then
		return
	end

	self._pathBusy = true
	local origin = root.Position
	local generationNpc = npc
	local thread = task.spawn(function()
		local path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			AgentCanJump = true,
			AgentCanClimb = false,
			WaypointSpacing = 4,
		})
		local ok = pcall(function()
			path:ComputeAsync(origin, target)
		end)
		if self._npc == generationNpc and ok and path.Status == Enum.PathStatus.Success then
			local waypoints = path:GetWaypoints()
			local nextWaypoint = waypoints[2] or waypoints[1]
			if nextWaypoint ~= nil then
				if nextWaypoint.Action == Enum.PathWaypointAction.Jump then
					humanoid.Jump = true
				end
				humanoid:MoveTo(nextWaypoint.Position)
			end
		elseif self._npc == generationNpc then
			humanoid:MoveTo(target)
		end
		if self._npc == generationNpc then
			self._pathBusy = false
		end
		self._pathThread = nil
	end)
	self._pathThread = thread
end

function SoloModeService:_IsHidden(player: Player): boolean
	local service = self._hideService
	if service == nil then
		local ok, result = pcall(function()
			return Knit.GetService("HideSpotService")
		end)
		if not ok then
			return false
		end
		self._hideService = result
		service = result
	end
	return service:IsHidden(player)
end

function SoloModeService:_Step(dt: number)
	local player = self._player
	local npc = self._npc
	if player == nil or npc == nil then
		return
	end
	local roundService = Knit.GetService("RoundService")
	if roundService:GetState() ~= "HuntPhase" then
		return
	end
	local character: Model? = player.Character
	local targetRootInstance: Instance? = if character ~= nil
		then character:FindFirstChild("HumanoidRootPart")
		else nil
	local targetRoot: BasePart? = if targetRootInstance ~= nil
			and targetRootInstance:IsA("BasePart")
		then targetRootInstance
		else nil
	local npcRootInstance: Instance? = npc:FindFirstChild("HumanoidRootPart")
	local npcRoot: BasePart? = if npcRootInstance ~= nil and npcRootInstance:IsA("BasePart")
		then npcRootInstance
		else nil
	local npcHumanoid: Humanoid? = npc:FindFirstChildOfClass("Humanoid")
	local targetHumanoid: Humanoid? = if character ~= nil
		then character:FindFirstChildOfClass("Humanoid")
		else nil
	if
		character == nil
		or targetRoot == nil
		or npcRoot == nil
		or npcHumanoid == nil
		or targetHumanoid == nil
	then
		return
	end
	if targetHumanoid.Health <= 0 then
		return
	end

	-- A hidden player is out of the AI's senses until they leave the spot. The
	-- closed container also blocks the line-of-sight ray, but clearing memory
	-- stops the stalker from camping the last known position forever.
	if self:_IsHidden(player) then
		self._lastSeen = nil
		npcHumanoid.WalkSpeed = StalkerConfig.Classes.Stalker.WalkSpeed
		return
	end

	local runtimeClock: any = self._runtimeClock
	runtimeClock.Now += dt
	self._detectElapsed += dt
	self._pathElapsed += dt
	local distance = (targetRoot.Position - npcRoot.Position).Magnitude
	if self._detectElapsed >= SoloConfig.DetectionIntervalSeconds then
		self._detectElapsed = 0
		local visible = self:_CanSeeTarget(npcRoot, targetRoot, npc, character)
		if visible then
			local sprinting = targetHumanoid.WalkSpeed >= 23
			local crouching = targetHumanoid.WalkSpeed <= 8
			local chance =
				SoloDetectionRules.ChancePercent(distance, sprinting, crouching, SoloConfig)
			if SoloDetectionRules.Detect(chance, math.random()) then
				self._lastSeen = targetRoot.Position
				self._memoryExpires = runtimeClock.Now + SoloConfig.SearchMemorySeconds
			end
		end
	end

	local target = self._lastSeen
	if
		target ~= nil
		and not SoloDetectionRules.ShouldKeepSearching(self._memoryExpires, runtimeClock.Now)
	then
		self._lastSeen = nil
		target = nil
	end
	if target ~= nil then
		npcHumanoid.WalkSpeed = StalkerConfig.Classes.Stalker.ChaseSpeed
		if self._pathElapsed >= SoloConfig.PathRefreshSeconds then
			self._pathElapsed = 0
			self:_StartPath(target)
		end
		if distance <= SoloConfig.AttackRange and runtimeClock.Now >= self._attackAt then
			self._attackAt = runtimeClock.Now + SoloConfig.AttackCooldownSeconds
			Knit.GetService("CombatService"):ApplyNpcDamage(player, SoloConfig.AttackDamage)
		end
	else
		npcHumanoid.WalkSpeed = StalkerConfig.Classes.Stalker.WalkSpeed
	end
end

function SoloModeService:GetHunterPosition(): Vector3?
	local npc: Model? = self._npc
	if npc == nil then
		return nil
	end
	local rootInstance: Instance? = npc:FindFirstChild("HumanoidRootPart")
	if rootInstance ~= nil and rootInstance:IsA("BasePart") then
		local rootPart = rootInstance :: BasePart
		return rootPart.Position
	end
	return nil
end

function SoloModeService:IsActive(): boolean
	return self._npc ~= nil and self._player ~= nil
end

return SoloModeService
