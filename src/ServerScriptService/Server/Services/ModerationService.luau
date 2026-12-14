--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local ModerationRules = require(script.Parent.Parent.Systems.ModerationRules)

local ModerationService = Knit.CreateService({
	Name = "ModerationService",
})

function ModerationService:KnitInit()
	self._reports = {} :: { ModerationRules.Report }
	self._audit = {} :: { [number]: { string } }
end

function ModerationService:KnitStart()
	NetServer.On("Notify", function(_player: Player, payload: any)
		-- Reserved: report UI uses a dedicated remote in a later slice.
		if type(payload) == "table" then
			return
		end
	end)
end

function ModerationService:Report(reporter: Player, targetUserId: number, reason: string): boolean
	local report: ModerationRules.Report = {
		ReporterUserId = reporter.UserId,
		TargetUserId = targetUserId,
		Reason = reason,
		At = os.time(),
	}
	if not ModerationRules.IsValidReport(report) then
		return false
	end
	table.insert(self._reports, report)
	return true
end

function ModerationService:AdminAction(
	permissionLevel: number,
	adminUserId: number,
	action: string,
	targetUserId: number
): boolean
	if not ModerationRules.AdminActionAllowed(permissionLevel, action) then
		return false
	end
	if self._audit[adminUserId] == nil then
		self._audit[adminUserId] = {}
	end
	table.insert(self._audit[adminUserId], `{action}:{targetUserId}:{os.time()}`)
	return true
end

function ModerationService:GetReportCount(): number
	local reports: { ModerationRules.Report } = self._reports
	return table.maxn(reports)
end

return ModerationService
