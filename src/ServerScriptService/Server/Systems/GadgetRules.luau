--!strict

export type GadgetContext = {
	Kind: string,
	Owned: boolean,
	Charges: number,
	CooldownEndsAt: number,
	Now: number,
	Distance: number,
	LineOfSightClear: boolean,
}

local GadgetRules = {}

function GadgetRules.CanUse(context: GadgetContext, config: any): boolean
	if not context.Owned then
		return false
	end
	if context.Charges <= 0 or context.Now < context.CooldownEndsAt then
		return false
	end
	if not context.LineOfSightClear or context.Distance > 30 then
		return false
	end
	return config.Kinds[context.Kind] == true
end

return GadgetRules
