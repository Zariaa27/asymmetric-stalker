--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)

local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local AbilityRules = require(script.Parent.Parent.Systems.AbilityRules)

local AbilityService = Knit.CreateService({
	Name = "AbilityService",
})

AbilityService.AbilityUsed = Signal.new()

function AbilityService:KnitInit()
	self._cooldowns = {} :: { [Player]: { [string]: number } }
end

function AbilityService:KnitStart()
	NetServer.On("Ability/Use", function(player: Player, payload: any)
		self:Use(player, payload)
	end)
end

function AbilityService:_Reset(player: Player)
	self._cooldowns[player] = {}
end

function AbilityService:Use(player: Player, payload: any): boolean
	if type(payload) ~= "table" or type(payload.abilityId) ~= "string" then
		return false
	end

	local roundService = nil
	local roleService = nil
	pcall(function()
		roundService = Knit.GetService("RoundService")
		roleService = Knit.GetService("RoleService")
	end)
	if roundService == nil or roleService == nil or roundService:GetState() ~= "HuntPhase" then
		return false
	end

	local role = roleService:GetRole(player.UserId) or ""
	local dataService = Knit.GetService("PlayerDataService")
	local data = dataService:GetData(player)
	local classId = ""
	if type(data) == "table" and type(data.Equipped) == "table" then
		classId = if role == "Hunter" then data.Equipped.StalkerClass else data.Equipped.HiderClass
	end
	if self._cooldowns[player] == nil then
		self:_Reset(player)
	end

	local now = os.clock()
	local allowed = AbilityRules.CanUse({
		AbilityId = payload.abilityId,
		ClassId = classId,
		Role = role,
		Now = now,
		CooldownEndsAt = self._cooldowns[player][payload.abilityId] or 0,
		Alive = true,
		HuntActive = true,
	})
	if not allowed then
		return false
	end

	local cooldown = 30
	if payload.abilityId == "SprintBurst" then
		cooldown = 20
	elseif payload.abilityId == "MimicMorph" or payload.abilityId == "Bloodscent" then
		cooldown = 18
	elseif payload.abilityId == "WardenSweep" then
		cooldown = 16
	elseif payload.abilityId == "StalkerLunge" then
		cooldown = 9
	elseif payload.abilityId == "PuppeteerHound" then
		cooldown = 30
	elseif payload.abilityId == "PuppeteerEcho" then
		cooldown = 15
	end
	self._cooldowns[player][payload.abilityId] = now + cooldown

	local character = player.Character
	if character ~= nil then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil and payload.abilityId == "SprintBurst" then
			humanoid.WalkSpeed = 29
			task.delay(2, function()
				if humanoid.Parent ~= nil then
					humanoid.WalkSpeed = 24
				end
			end)
		end
	end

	NetServer.Fire(player, "Gadget/State", {
		gadgetId = payload.abilityId,
		cooldownEndsAt = self._cooldowns[player][payload.abilityId],
		charges = 1,
	})
	self.AbilityUsed:Fire(player, payload.abilityId)
	return true
end

return AbilityService
