--!strict

export type AbilityContext = {
	AbilityId: string,
	ClassId: string,
	Role: string,
	Now: number,
	CooldownEndsAt: number,
	Alive: boolean,
	HuntActive: boolean,
}

local AbilityRules = {}

function AbilityRules.CanUse(context: AbilityContext): boolean
	if not context.Alive or not context.HuntActive or context.Now < context.CooldownEndsAt then
		return false
	end
	if context.AbilityId == "SprintBurst" then
		return context.Role == "Hider" and context.ClassId == "Sprinter"
	elseif context.AbilityId == "MimicMorph" then
		return context.Role == "Hider" and context.ClassId == "Mimic"
	elseif context.AbilityId == "InstantDecoy" then
		return context.Role == "Hider" and context.ClassId == "Tinkerer"
	elseif context.AbilityId == "WardenSweep" or context.AbilityId == "WardenSnare" then
		return context.Role == "Hunter" and context.ClassId == "Warden"
	elseif context.AbilityId == "Bloodscent" or context.AbilityId == "StalkerLunge" then
		return context.Role == "Hunter" and context.ClassId == "Stalker"
	elseif context.AbilityId == "PuppeteerHound" or context.AbilityId == "PuppeteerEcho" then
		return context.Role == "Hunter" and context.ClassId == "Puppeteer"
	end
	return false
end

return AbilityRules
