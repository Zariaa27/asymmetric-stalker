--!strict

return function(h: any)
	local ZoneConfig = require("../../src/ReplicatedStorage/Shared/Config/ZoneConfig")
	local ZoneRules = require("../../src/ServerScriptService/Server/Systems/ZoneRules")

	h:Test("static zone stages use GDD thresholds", function()
		assert(ZoneRules.StageForRemaining(180) == "Stage1", "full hunt should be stage 1")
		assert(
			ZoneRules.StageForRemaining(45) == "Stage2",
			"45 seconds remaining should be stage 2"
		)
		assert(
			ZoneRules.StageForRemaining(15) == "Stage3",
			"15 seconds remaining should be stage 3"
		)
		assert(ZoneConfig.Escalation.At60.HunterSpeedBonus == 1.5, "stage 60 should add 1.5 speed")
	end)

	h:Test("outside-zone detection uses horizontal radius", function()
		assert(
			not ZoneRules.IsOutside({ X = 10, Y = 5, Z = 0 }, { X = 0, Y = 0, Z = 0 }, 38),
			"inside point should not be outside"
		)
		assert(
			ZoneRules.IsOutside({ X = 40, Y = 5, Z = 0 }, { X = 0, Y = 0, Z = 0 }, 38),
			"outside point should be outside"
		)
	end)

	h:Test("escalation flags activate at exact thresholds", function()
		local flags = ZoneRules.EscalationForRemaining(30)
		assert(
			flags.Tightens and flags.Stage2 and flags.SuddenDeath and not flags.Stage3,
			"30-second flags should match GDD"
		)
	end)
end
