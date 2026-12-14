--!strict

local RetentionRules = {}

function RetentionRules.UtcDate(timestamp: number): string
	return os.date("!%Y-%m-%d", timestamp)
end

function RetentionRules.UtcWeek(timestamp: number): string
	return os.date("!%Y-W%W", timestamp)
end

function RetentionRules.ClaimDaily(
	progress: { [string]: number },
	questTargets: { [string]: number }
): { [string]: boolean }
	local claimed = {}
	for questId, target in questTargets do
		claimed[questId] = (progress[questId] or 0) >= target
	end
	return claimed
end

function RetentionRules.MasteryLevel(totalXP: number): number
	if totalXP < 0 then
		return 1
	end
	return math.clamp(math.floor(totalXP / 100) + 1, 1, 20)
end

function RetentionRules.BattlePassTier(seasonXP: number): number
	return math.clamp(math.floor(math.max(0, seasonXP) / 1000) + 1, 1, 50)
end

function RetentionRules.LoginReward(day: number): string
	if day >= 7 then
		return "Crate"
	end
	return "Coins"
end

return RetentionRules
