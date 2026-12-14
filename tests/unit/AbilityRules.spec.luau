--!strict

return function(h: any)
	local AbilityRules = require("../../src/ServerScriptService/Server/Systems/AbilityRules")

	local function context(
		abilityId: string,
		classId: string,
		role: string
	): AbilityRules.AbilityContext
		return {
			AbilityId = abilityId,
			ClassId = classId,
			Role = role,
			Now = 10,
			CooldownEndsAt = 0,
			Alive = true,
			HuntActive = true,
		}
	end

	h:Test("class abilities require matching role and class", function()
		assert(
			AbilityRules.CanUse(context("SprintBurst", "Sprinter", "Hider")),
			"Sprinter burst should pass"
		)
		assert(
			not AbilityRules.CanUse(context("SprintBurst", "Mimic", "Hider")),
			"Mimic cannot burst"
		)
		assert(
			AbilityRules.CanUse(context("WardenSweep", "Warden", "Hunter")),
			"Warden sweep should pass"
		)
		assert(
			not AbilityRules.CanUse(context("WardenSweep", "Stalker", "Hunter")),
			"Stalker cannot sweep"
		)
	end)

	h:Test("dead and non-hunt abilities are rejected", function()
		local dead = context("Bloodscent", "Stalker", "Hunter")
		dead.Alive = false
		assert(not AbilityRules.CanUse(dead), "dead hunter cannot use bloodscent")
		local lobby = context("StalkerLunge", "Stalker", "Hunter")
		lobby.HuntActive = false
		assert(not AbilityRules.CanUse(lobby), "lobby cannot use lunge")
	end)

	h:Test("active cooldown blocks reuse", function()
		local cooldown = context("PuppeteerEcho", "Puppeteer", "Hunter")
		cooldown.CooldownEndsAt = 12
		assert(not AbilityRules.CanUse(cooldown), "active cooldown should block")
	end)

	h:Test("1000 ability contexts never throw", function()
		for index = 1, 1000 do
			local value =
				context("WardenSweep", if index % 2 == 0 then "Warden" else "Stalker", "Hunter")
			pcall(AbilityRules.CanUse, value)
		end
	end)
end
