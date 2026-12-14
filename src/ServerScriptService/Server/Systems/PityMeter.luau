--!strict

local RoleConfig = require("../../../ReplicatedStorage/Shared/Config/RoleConfig")

local PityMeter = {}

function PityMeter.Chance(
	missedRounds: number,
	volunteered: boolean,
	hardFloorReached: boolean
): number
	local missed = math.clamp(math.floor(missedRounds), 0, 6)
	local chance = (1 + (0.55 * missed) + (if volunteered then 2.5 else 0))
		/ (1 + (0.55 * missed) + (if volunteered then 2.5 else 0) + 10)
	chance *= 100
	if hardFloorReached then
		chance = math.max(chance, 75)
	end
	return math.clamp(math.floor(chance + 0.5), 0, 100)
end

function PityMeter.Weight(missedRounds: number, volunteered: boolean): number
	return 1
		+ (RoleConfig.PityPerMiss * math.clamp(missedRounds, 0, 6))
		+ (if volunteered then RoleConfig.VolunteerBoost else 0)
end

return PityMeter
