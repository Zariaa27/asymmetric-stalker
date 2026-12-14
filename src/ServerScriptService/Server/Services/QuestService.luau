--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local QuestConfig = require(ReplicatedStorage.Shared.Config.QuestConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local RetentionRules = require(script.Parent.Parent.Systems.RetentionRules)

local QuestService = Knit.CreateService({
	Name = "QuestService",
})

local dailyConfig: any = QuestConfig.Daily
local weeklyConfig: any = QuestConfig.Weekly

local function dailyTemplate(): { [string]: any }
	local result: { [string]: any } = {}
	for _, questId in QuestConfig.BaseDailyIds do
		local definition = dailyConfig[questId]
		result[questId] =
			{ Progress = 0, Claimed = false, Rerolled = false, Target = definition.Target }
	end
	return result
end

local function weeklyTemplate(): { [string]: any }
	local result: { [string]: any } = {}
	for questId, definition in weeklyConfig do
		result[questId] =
			{ Progress = 0, Claimed = false, Rerolled = false, Target = definition.Target }
	end
	return result
end

function QuestService:KnitInit()
	self._trove = Trove.new()
end

function QuestService:KnitStart()
	local playerData = Knit.GetService("PlayerDataService")
	self._trove:Add(playerData.ProfileLoaded:Connect(function(player: Player)
		self:RefreshUtc(player)
	end))
	NetServer.On("Quest/Claim", function(player: Player, payload: any)
		if type(payload) == "table" then
			self:Claim(player, payload.questId)
		end
	end)
	NetServer.On("Quest/Reroll", function(player: Player, payload: any)
		if type(payload) == "table" then
			self:Reroll(player, payload.questId)
		end
	end)
end

function QuestService:KnitStop()
	self._trove:Clean()
end

function QuestService:RefreshUtc(player: Player): boolean
	local timestamp = os.time()
	return Knit.GetService("PlayerDataService"):RefreshQuests(
		player,
		RetentionRules.UtcDate(timestamp),
		RetentionRules.UtcWeek(timestamp),
		dailyTemplate(),
		weeklyTemplate()
	)
end

function QuestService:RecordEvent(player: Player, questId: string, amount: number): boolean
	self:RefreshUtc(player)
	local period = if dailyConfig[questId] ~= nil then "Daily" else "Weekly"
	if dailyConfig[questId] == nil and weeklyConfig[questId] == nil then
		return false
	end
	return Knit.GetService("PlayerDataService"):ProgressQuest(player, period, questId, amount)
end

function QuestService:Claim(player: Player, questId: any): boolean
	if type(questId) ~= "string" then
		return false
	end
	self:RefreshUtc(player)
	local daily = dailyConfig[questId]
	if daily ~= nil then
		return Knit.GetService("PlayerDataService")
			:ClaimQuestReward(player, "Daily", questId, daily.Target, daily.RewardCoins, 0)
	end
	local weekly = weeklyConfig[questId]
	if weekly ~= nil then
		return Knit.GetService("PlayerDataService"):ClaimQuestReward(
			player,
			"Weekly",
			questId,
			weekly.Target,
			weekly.RewardCoins,
			weekly.RewardCrate
		)
	end
	return false
end

function QuestService:Reroll(player: Player, questId: any): boolean
	if type(questId) ~= "string" or dailyConfig[questId] == nil then
		return false
	end
	self:RefreshUtc(player)
	local replacement = if questId == "EscapeRound" then "PlayHunter" else "EscapeRound"
	local config = dailyConfig[replacement]
	if config == nil then
		return false
	end
	return Knit.GetService("PlayerDataService")
		:RerollDailyQuest(player, questId, replacement, config.Target)
end

function QuestService:GetCompleted(player: Player): { [string]: boolean }
	self:RefreshUtc(player)
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Quests) ~= "table" then
		return {}
	end
	local progress = {}
	for questId, quest in data.Quests.Daily do
		progress[questId] = quest.Progress or 0
	end
	local targets: { [string]: number } = {}
	for questId, quest in dailyConfig do
		targets[questId] = quest.Target
	end
	return RetentionRules.ClaimDaily(progress, targets)
end

return QuestService
