--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local QuestConfig = require(ReplicatedStorage.Shared.Config.QuestConfig)
local RetentionRules = require(script.Parent.Parent.Systems.RetentionRules)

local QuestService = Knit.CreateService({
	Name = "QuestService",
})

function QuestService:RefreshUtc(player: Player)
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Quests) ~= "table" then
		return false
	end
	local utc = RetentionRules.UtcDate(os.time())
	if data.Quests.DailyDate ~= utc then
		data.Quests.DailyDate = utc
		data.Quests.Daily = {
			SurviveRounds = { Progress = 0, Claimed = false, Rerolled = false },
			StunHunter = { Progress = 0, Claimed = false, Rerolled = false },
			WinHunter = { Progress = 0, Claimed = false, Rerolled = false },
		}
	end
	if data.Quests.WeeklyDate == "" then
		data.Quests.WeeklyDate = utc
		data.Quests.Weekly = {}
	end
	return true
end

function QuestService:GetCompleted(player: Player): { [string]: boolean }
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Quests) ~= "table" then
		return {}
	end
	local progress = {}
	for questId, quest in data.Quests.Daily do
		progress[questId] = quest.Progress or 0
	end
	return RetentionRules.ClaimDaily(progress, {
		SurviveRounds = QuestConfig.Daily.SurviveRounds.Target,
		StunHunter = QuestConfig.Daily.StunHunter.Target,
		WinHunter = QuestConfig.Daily.WinHunter.Target,
	})
end

return QuestService
