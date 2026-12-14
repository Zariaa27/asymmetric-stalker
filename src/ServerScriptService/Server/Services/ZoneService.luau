--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)
local ZoneConfig = require(ReplicatedStorage.Shared.Config.ZoneConfig)
local ZoneRules = require(script.Parent.Parent.Systems.ZoneRules)

local ZoneService = Knit.CreateService({
	Name = "ZoneService",
})

function ZoneService:KnitInit()
	self._cancel = nil :: (() -> ())?
	self._stage = "Stage1"
	self._elapsed = 0
end

function ZoneService:KnitStart()
	local scheduler = Scheduler.GetShared()
	self._cancel = scheduler:Add("ZoneService", function(dt: number)
		self._elapsed += dt
		if self._elapsed < 1 then
			return
		end
		self._elapsed = 0
		self:_Update()
	end, 20)
	scheduler:Start()
end

function ZoneService:KnitStop()
	local cancel: (() -> ())? = self._cancel
	if cancel ~= nil then
		(cancel :: () -> ())()
	end
	self._cancel = nil
end

function ZoneService:_Update()
	local roundService = nil
	pcall(function()
		roundService = Knit.GetService("RoundService")
	end)
	if roundService == nil or roundService:GetState() ~= "HuntPhase" then
		return
	end
	local snapshot = roundService:GetSnapshot()
	local remaining = math.max(0, (snapshot.EndsAt or snapshot.ServerTime) - snapshot.ServerTime)
	local stage = ZoneRules.StageForRemaining(remaining)
	if stage ~= self._stage then
		self._stage = stage
		NetServer.FireAll("Notify", { kind = "zone", text = stage })
	end
end

function ZoneService:GetStage(): string
	return self._stage
end

function ZoneService:GetRadius(): number
	if self._stage == "Stage2" then
		return ZoneConfig.Stages.Stage2.Radius
	elseif self._stage == "Stage3" then
		return ZoneConfig.Stages.Stage3.Radius
	end
	return ZoneConfig.Stages.Stage1.Radius
end

return ZoneService
