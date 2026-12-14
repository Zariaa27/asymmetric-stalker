--!strict

local QuestRules = {}

function QuestRules.CanClaim(progress: number, target: number, claimed: boolean): boolean
	return not claimed and progress >= target and target > 0
end

function QuestRules.CanReroll(quest: any, daily: any): boolean
	if type(quest) ~= "table" or quest.Claimed == true or quest.Rerolled == true then
		return false
	end
	for _, entry in daily do
		if type(entry) == "table" and entry.Rerolled == true then
			return false
		end
	end
	return true
end

return QuestRules
