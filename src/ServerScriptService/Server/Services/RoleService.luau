--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local RoleConfig = require(ReplicatedStorage.Shared.Config.RoleConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local RoleAllocator = require(script.Parent.Parent.Systems.RoleAllocator)

local RoleService = Knit.CreateService({
	Name = "RoleService",
})

RoleService.Assigned = Signal.new()

function RoleService:KnitInit()
	self._trove = Trove.new()
	self._assignments = {} :: { [number]: string }
	self._recentHunterIds = {} :: { [number]: number }
	self._roundIndex = 0
	self._declinedRounds = {} :: { [number]: number }
end

function RoleService:KnitStart()
	local playerData = Knit.GetService("PlayerDataService")
	NetServer.On("Class/SelectHider", function(player: Player, payload: any)
		if type(payload) == "table" and type(payload.classId) == "string" then
			playerData:SetHiderClass(player, payload.classId)
		end
	end)
	NetServer.On("Class/SelectStalker", function(player: Player, payload: any)
		if type(payload) == "table" and type(payload.classId) == "string" then
			playerData:SetStalkerClass(player, payload.classId)
		end
	end)

	self._trove:Add(NetServer.On("Round/VolunteerHunter", function(player: Player, payload: any)
		if type(payload) ~= "table" or type(payload.enabled) ~= "boolean" then
			return
		end
		playerData:SetVolunteerBoost(player, payload.enabled)
	end))
end

function RoleService:KnitStop()
	self._trove:Clean()
end

function RoleService:Assign(candidates: { any }, roundIndex: number?): { HunterIds: { number } }
	local index: number = if roundIndex ~= nil then roundIndex else self._roundIndex + 1
	self._roundIndex = index

	local monetizationService: any = nil
	pcall(function()
		monetizationService = Knit.GetService("MonetizationService")
	end)
	local allocatorCandidates: { RoleAllocator.Candidate } = {}
	for _, candidate in candidates do
		local pity = candidate.Pity
		local missedValue = if type(pity) == "table" then pity.MissedHunterRounds else 0
		local missed = if type(missedValue) == "number" then missedValue else 0
		local hunterWeight = 1
		local player = Players:GetPlayerByUserId(candidate.Id)
		if
			player ~= nil
			and monetizationService ~= nil
			and monetizationService:HasPass(player, "HunterBias")
		then
			local bias = math.min(RoleConfig.HunterBiasCap, missed * RoleConfig.HunterBiasPerMiss)
			hunterWeight += bias
		end
		table.insert(allocatorCandidates, {
			Id = candidate.Id,
			MissedHunterRounds = missed,
			VolunteerBoostActive = if type(pity) == "table"
				then pity.VolunteerBoostActive == true
				else false,
			VolunteerDeclinedRounds = self._declinedRounds[candidate.Id] or 0,
			HunterWeight = hunterWeight,
			LastHunterRoundIndex = if type(pity) == "table"
					and type(pity.LastHunterRoundIndex) == "number"
				then pity.LastHunterRoundIndex
				else 0,
		})
	end

	local result =
		RoleAllocator.Assign(allocatorCandidates, RoleConfig, index, self._recentHunterIds)
	self._assignments = {} :: { [number]: string }
	for _, id in result.HunterIds do
		self._assignments[id] = "Hunter"
		self._recentHunterIds[id] = index
		for _, candidate in allocatorCandidates do
			if candidate.Id == id then
				self._declinedRounds[candidate.Id] = 0
			end
		end
	end
	for _, candidate in allocatorCandidates do
		if self._assignments[candidate.Id] == nil then
			self._assignments[candidate.Id] = "Hider"
		end
	end

	for id, role in self._assignments do
		local player = Players:GetPlayerByUserId(id)
		if player ~= nil then
			NetServer.Fire(player, "Role/Assigned", {
				role = role,
				classId = if role == "Hunter" then "Warden" else "Mimic",
			})
		end
	end

	self.Assigned:Fire({ roundIndex = index, hunterIds = result.HunterIds })
	return { HunterIds = result.HunterIds }
end

function RoleService:AssignSolo(player: Player)
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	local classId = if type(data) == "table" and type(data.Equipped) == "table"
		then data.Equipped.HiderClass
		else "Mimic"
	self._assignments = { [player.UserId] = "Hider" }
	NetServer.Fire(player, "Role/Assigned", { role = "Hider", classId = classId })
end

function RoleService:GetRole(userId: number): string?
	return self._assignments[userId]
end

function RoleService:GetRoundIndex(): number
	return self._roundIndex
end

return RoleService
