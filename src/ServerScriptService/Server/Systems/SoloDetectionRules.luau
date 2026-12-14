--!strict

local SoloDetectionRules = {}

function SoloDetectionRules.ChancePercent(
	distance: number,
	sprinting: boolean,
	crouching: boolean,
	config: any
): number
	local chance = config.DetectionPercent.Far
	if distance <= 18 then
		chance = config.DetectionPercent.Close
	elseif distance <= 35 then
		chance = config.DetectionPercent.Near
	elseif distance <= 60 then
		chance = config.DetectionPercent.Mid
	end
	if sprinting then
		chance += config.DetectionPercent.SprintBonus
	end
	if crouching then
		chance -= config.DetectionPercent.CrouchPenalty
	end
	return math.clamp(chance, 1, 90)
end

function SoloDetectionRules.Detect(chancePercent: number, roll: number): boolean
	return roll >= 0 and roll < 1 and roll * 100 < chancePercent
end

function SoloDetectionRules.ShouldKeepSearching(memoryExpiresAt: number, now: number): boolean
	return now < memoryExpiresAt
end

return SoloDetectionRules
