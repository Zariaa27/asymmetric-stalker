--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)

local FeatureFlagService = Knit.CreateService({
	Name = "FeatureFlagService",
})

function FeatureFlagService:KnitInit()
	self._flags = {
		BattlePass = true,
		PrivateLobbies = true,
		Crates = true,
		Shop = true,
		PaidProducts = false,
		PaidPasses = false,
		OpenBeta = true,
	}
end

function FeatureFlagService:IsEnabled(flag: string): boolean
	return self._flags[flag] == true
end

function FeatureFlagService:Set(flag: string, enabled: boolean): boolean
	if type(flag) ~= "string" or type(enabled) ~= "boolean" then
		return false
	end
	self._flags[flag] = enabled
	return true
end

return FeatureFlagService
