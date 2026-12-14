--!strict

export type Report = {
	ReporterUserId: number,
	TargetUserId: number,
	Reason: string,
	At: number,
}

local ModerationRules = {}

function ModerationRules.IsValidReport(report: Report): boolean
	return report.ReporterUserId > 0
		and report.TargetUserId > 0
		and report.ReporterUserId ~= report.TargetUserId
		and string.len(report.Reason) >= 3
		and string.len(report.Reason) <= 32
end

function ModerationRules.AdminActionAllowed(permissionLevel: number, action: string): boolean
	if action == "ban" or action == "refund" or action == "grant" then
		return permissionLevel >= 3
	end
	return false
end

return ModerationRules
