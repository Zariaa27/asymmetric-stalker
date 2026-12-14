--!strict

return function(h: any)
	local HideSpotRules = require("../../src/ServerScriptService/Server/Systems/HideSpotRules")

	h:Test("only living hiders close enough can enter hiding spots", function()
		local base: HideSpotRules.Candidate = {
			HasCharacter = true,
			Alive = true,
			Hidden = false,
			Role = "Hider",
			Distance = 5,
		}
		assert(HideSpotRules.CanEnter(base, 10).Allowed, "eligible hider should enter")

		local hunter = table.clone(base)
		hunter.Role = "Hunter"
		assert(not HideSpotRules.CanEnter(hunter, 10).Allowed, "hunter must not hide")

		local spectator = table.clone(base)
		spectator.Role = nil
		assert(not HideSpotRules.CanEnter(spectator, 10).Allowed, "unassigned role must not hide")

		local tooFar = table.clone(base)
		tooFar.Distance = 11
		assert(not HideSpotRules.CanEnter(tooFar, 10).Allowed, "out-of-range player must not hide")

		local dead = table.clone(base)
		dead.Alive = false
		assert(not HideSpotRules.CanEnter(dead, 10).Allowed, "dead player must not hide")
	end)

	h:Test("hiding spot prompts have explicit open, close, and leave actions", function()
		assert(
			HideSpotRules.PromptText(false, "Freezer") == "Hide in Freezer",
			"hide prompt should describe the container"
		)
		assert(
			HideSpotRules.PromptText(true, "Freezer") == "Leave",
			"hidden player needs leave action"
		)
		assert(HideSpotRules.RestingPromptText(false) == "Open", "closed door should open")
		assert(HideSpotRules.RestingPromptText(true) == "Close", "open door should close")
	end)
end
