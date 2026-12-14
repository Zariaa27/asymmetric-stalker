--!strict

return function(h: any)
	local LiveOpsConfig = require("../../src/ReplicatedStorage/Shared/Config/LiveOpsConfig")
	local LiveOpsRules = require("../../src/ServerScriptService/Server/Systems/LiveOpsRules")
	local ModerationRules = require("../../src/ServerScriptService/Server/Systems/ModerationRules")
	local LeaderboardRules =
		require("../../src/ServerScriptService/Server/Systems/LeaderboardRules")

	h:Test("soft-launch targets use configured thresholds", function()
		assert(LiveOpsRules.PublishReady(0.995, 0.30, 0.12, LiveOpsConfig), "targets should pass")
		assert(
			not LiveOpsRules.PublishReady(0.98, 0.30, 0.12, LiveOpsConfig),
			"crash-free target should block"
		)
	end)

	h:Test("mobile performance gate requires 55 FPS and bounded memory", function()
		assert(LiveOpsRules.PerformanceReady(55, 32, LiveOpsConfig), "55 FPS and 32MB should pass")
		assert(not LiveOpsRules.PerformanceReady(45, 32, LiveOpsConfig), "low FPS should block")
	end)

	h:Test("moderation reports and admin actions validate", function()
		assert(
			ModerationRules.IsValidReport({
				ReporterUserId = 1,
				TargetUserId = 2,
				Reason = "Cheating",
				At = 1,
			}),
			"valid report should pass"
		)
		assert(not ModerationRules.IsValidReport({
			ReporterUserId = 1,
			TargetUserId = 1,
			Reason = "Cheating",
			At = 1,
		}), "self report should fail")
		assert(ModerationRules.AdminActionAllowed(3, "ban"), "level 3 should ban")
		assert(not ModerationRules.AdminActionAllowed(2, "ban"), "level 2 should not ban")
	end)

	h:Test("weekly leaderboard sorts descending and ties by id", function()
		local sorted = LeaderboardRules.Sort({ B = 100, A = 100, C = 50 })
		assert(sorted[1].Id == "A", "ties should sort by id")
		assert(sorted[2].Id == "B", "second tie should sort by id")
		assert(sorted[3].Id == "C", "lower score should be third")
	end)
end
