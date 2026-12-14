--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local MasteryConfig = require(ReplicatedStorage.Shared.Config.MasteryConfig)

local MasteryService = Knit.CreateService({
	Name = "MasteryService",
})

function MasteryService:AddXP(player: Player, classId: string, xp: number): boolean
	if type(classId) ~= "string" or type(xp) ~= "number" then
		return false
	end
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Mastery) ~= "table" then
		return false
	end
	local mastery = data.Mastery[classId]
	if type(mastery) ~= "table" then
		mastery = { Level = 1, XP = 0 }
		data.Mastery[classId] = mastery
	end
	mastery.XP = math.clamp((mastery.XP or 0) + math.max(0, math.floor(xp)), 0, 1_000_000_000)
	mastery.Level = math.clamp(math.floor(mastery.XP / 100) + 1, 1, MasteryConfig.MaxLevel)
	return true
end

return MasteryService
