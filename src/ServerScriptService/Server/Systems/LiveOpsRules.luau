--!strict

local LiveOpsRules = {}

function LiveOpsRules.PublishReady(crashFree: number, d1: number, d7: number, config: any): boolean
	return crashFree >= config.CrashFreeTarget and d1 >= config.D1Target and d7 >= config.D7Target
end

function LiveOpsRules.PerformanceReady(
	minimumFps: number,
	maxMemoryGrowthMb: number,
	config: any
): boolean
	return minimumFps >= config.MidTierAndroidFpsTarget and maxMemoryGrowthMb <= 64
end

function LiveOpsRules.RefundSafe(grantedIds: any, purchaseId: string): boolean
	return type(grantedIds) == "table" and grantedIds[purchaseId] == true
end

return LiveOpsRules
