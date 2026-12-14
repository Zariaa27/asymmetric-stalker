--!strict

return function(h: any)
	local SoloConfig = require("../../src/ReplicatedStorage/Shared/Config/SoloConfig")
	local SoloDetectionRules =
		require("../../src/ServerScriptService/Server/Systems/SoloDetectionRules")

	h:Test("solo stalker detection chance responds to distance and movement", function()
		local far = SoloDetectionRules.ChancePercent(90, false, false, SoloConfig)
		local close = SoloDetectionRules.ChancePercent(10, false, false, SoloConfig)
		local sprint = SoloDetectionRules.ChancePercent(90, true, false, SoloConfig)
		local crouch = SoloDetectionRules.ChancePercent(30, false, true, SoloConfig)
		assert(close > far, "closer target should be easier to detect")
		assert(sprint > far, "sprint should increase detect chance")
		assert(
			crouch < SoloDetectionRules.ChancePercent(30, false, false, SoloConfig),
			"crouch should reduce detect chance"
		)
	end)

	h:Test("probability roll stays deterministic at boundaries", function()
		assert(SoloDetectionRules.Detect(10, 0.05), "low roll should detect")
		assert(not SoloDetectionRules.Detect(10, 0.5), "high roll should miss")
		assert(not SoloDetectionRules.Detect(0, 0), "zero chance should miss")
	end)

	h:Test("last-seen memory expires on schedule", function()
		assert(SoloDetectionRules.ShouldKeepSearching(15, 14), "memory should remain active")
		assert(not SoloDetectionRules.ShouldKeepSearching(15, 15), "memory expires at timestamp")
	end)
end
