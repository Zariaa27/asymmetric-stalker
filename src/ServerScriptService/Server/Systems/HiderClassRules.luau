--!strict

local HiderClassRules = {}

export type HiderContext = {
	ClassId: string,
	Stamina: number,
	WalkSpeed: number,
	Owned: boolean,
}

function HiderClassRules.IsValidClass(classId: string, config: any): boolean
	return config.Classes[classId] ~= nil
end

function HiderClassRules.Apply(context: HiderContext, config: any): HiderContext
	if not HiderClassRules.IsValidClass(context.ClassId, config) then
		return {
			ClassId = "Mimic",
			Stamina = 130,
			WalkSpeed = 24,
			Owned = context.Owned,
		}
	end
	local rules = config.Classes[context.ClassId]
	return {
		ClassId = context.ClassId,
		Stamina = rules.Stamina,
		WalkSpeed = rules.WalkSpeed,
		Owned = context.Owned,
	}
end

return HiderClassRules
