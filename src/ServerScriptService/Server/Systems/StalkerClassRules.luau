--!strict

local StalkerClassRules = {}

export type StalkerContext = {
	ClassId: string,
	WalkSpeed: number,
	ChaseSpeed: number,
	Owned: boolean,
}

function StalkerClassRules.IsValidClass(classId: string, config: any): boolean
	return config.Classes[classId] ~= nil
end

function StalkerClassRules.Apply(context: StalkerContext, config: any): StalkerContext
	if not StalkerClassRules.IsValidClass(context.ClassId, config) then
		return {
			ClassId = "Warden",
			WalkSpeed = 17,
			ChaseSpeed = 19.5,
			Owned = context.Owned,
		}
	end
	local rules = config.Classes[context.ClassId]
	return {
		ClassId = context.ClassId,
		WalkSpeed = rules.WalkSpeed,
		ChaseSpeed = rules.ChaseSpeed,
		Owned = context.Owned,
	}
end

return StalkerClassRules
