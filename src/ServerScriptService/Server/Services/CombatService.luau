--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local CombatConfig = require(ReplicatedStorage.Shared.Config.CombatConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local HitValidator = require(script.Parent.Parent.Systems.HitValidator)
local SpectatorManager = require(script.Parent.Parent.Systems.SpectatorManager)

local CombatService = Knit.CreateService({
	Name = "CombatService",
})

CombatService.HitConfirmed = Signal.new()

function CombatService:KnitInit()
	self._trove = Trove.new()
	self._cooldowns = {} :: { [Player]: number }
	self._iframes = {} :: { [Player]: number }
	self._health = {} :: { [Player]: number }
	self._alive = {} :: { [Player]: boolean }
	self._spectators = SpectatorManager.new()
end

function CombatService:KnitStart()
	NetServer.On("Combat/Attack", function(player: Player, _payload: any)
		self:TryClaw(player)
	end)

	self._trove:Add(Players.PlayerAdded:Connect(function(player: Player)
		self:_ResetPlayer(player)
	end))
	self._trove:Add(Players.PlayerRemoving:Connect(function(player: Player)
		self:_ResetPlayer(player)
	end))

	for _, player in Players:GetPlayers() do
		self:_ResetPlayer(player)
	end
end

function CombatService:KnitStop()
	self._trove:Clean()
end

function CombatService:_ResetPlayer(player: Player)
	self._cooldowns[player] = 0
	self._iframes[player] = 0
	self._health[player] = CombatConfig.MaxHealth
	self._alive[player] = true
	SpectatorManager.Exit(self._spectators, player)
end

function CombatService:ResetForRound()
	for _, player in Players:GetPlayers() do
		self:_ResetPlayer(player)
		local character = player.Character
		if character ~= nil then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid ~= nil then
				humanoid.MaxHealth = CombatConfig.MaxHealth
				humanoid.Health = CombatConfig.MaxHealth
			end
		end
	end
end

function CombatService:IsAlive(player: Player): boolean
	return self._alive[player] == true
end

function CombatService:GetHealth(player: Player): number
	return self._health[player] or 0
end

function CombatService:IsIFrame(player: Player, now: number): boolean
	local untilTime = self._iframes[player] or 0
	return now < untilTime
end

function CombatService:TryClaw(player: Player): boolean
	local now = os.clock()
	local roundService = nil
	pcall(function()
		roundService = Knit.GetService("RoundService")
	end)
	if roundService == nil or roundService:GetState() ~= "HuntPhase" then
		return false
	end
	if not self:IsAlive(player) then
		return false
	end
	if now < (self._cooldowns[player] or 0) then
		return false
	end

	local roleService = nil
	pcall(function()
		roleService = Knit.GetService("RoleService")
	end)
	if roleService == nil or roleService:GetRole(player.UserId) ~= "Hunter" then
		return false
	end

	self._cooldowns[player] = now + CombatConfig.CooldownSeconds

	local attackerCharacter = player.Character
	if attackerCharacter == nil then
		return false
	end
	local root = attackerCharacter:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end

	for _, target in Players:GetPlayers() do
		if target == player or not self:IsAlive(target) or self:IsIFrame(target, now) then
			continue
		end
		if roleService:GetRole(target.UserId) == "Hunter" then
			continue
		end
		if target:GetAttribute("Hidden") == true then
			continue
		end

		local targetCharacter = target.Character
		if targetCharacter == nil then
			continue
		end
		local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
		if not targetRoot or not targetRoot:IsA("BasePart") then
			continue
		end

		local losClear = true
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { attackerCharacter, targetCharacter }
		local ray = workspace:Raycast(root.Position, targetRoot.Position - root.Position, params)
		losClear = ray == nil

		local forward = root.CFrame.LookVector
		if
			HitValidator.Validate({
				Origin = root.Position,
				Forward = forward,
				Target = {
					Position = targetRoot.Position,
					Radius = 2,
					Morphed = false,
				},
				Range = CombatConfig.ClawRange,
				ConeDegrees = CombatConfig.ClawConeDegrees,
				MorphedPadding = CombatConfig.MorphedPadding,
				LineOfSightClear = losClear,
			})
		then
			self:_ApplyDamage(target, CombatConfig.ClawDamage, now)
			NetServer.Fire(target, "Combat/Hit", {
				targetUserId = target.UserId,
				damage = CombatConfig.ClawDamage,
				fromUserId = player.UserId,
			})
			self.HitConfirmed:Fire(player, target, CombatConfig.ClawDamage)
		end
	end

	return true
end

function CombatService:_ApplyDamage(target: Player, damage: number, now: number)
	local health = math.max(0, (self._health[target] or CombatConfig.MaxHealth) - damage)
	self._health[target] = health
	self._iframes[target] = now + CombatConfig.IFrameSeconds
	if health <= 0 then
		self._alive[target] = false
		SpectatorManager.Enter(self._spectators, target)
		local humanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil then
			humanoid.Health = 0
		end
	end
end

function CombatService:ApplyNpcDamage(target: Player, damage: number): boolean
	local now = os.clock()
	if not self:IsAlive(target) or self:IsIFrame(target, now) then
		return false
	end
	self:_ApplyDamage(target, math.max(0, damage), now)
	NetServer.Fire(target, "Combat/Hit", {
		targetUserId = target.UserId,
		damage = damage,
		fromUserId = 0,
	})
	if not self:IsAlive(target) then
		local roundService = nil
		pcall(function()
			roundService = Knit.GetService("RoundService")
		end)
		if roundService ~= nil then
			roundService:EndHunt("solo hider eliminated")
		end
	end
	return true
end

function CombatService:Eliminate(target: Player): boolean
	if not self:IsAlive(target) then
		return false
	end
	self:_ApplyDamage(target, CombatConfig.MaxHealth, os.clock())
	return true
end

return CombatService
