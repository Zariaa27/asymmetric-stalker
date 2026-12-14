--!strict

return function(h: any)
	local ModeRules = require("../../src/ServerScriptService/Server/Systems/ModeRules")
	local ModeConfig = require("../../src/ReplicatedStorage/Shared/Config/ModeConfig")

	h:Test("solo requires an explicit solo choice from a lone player", function()
		assert(ModeRules.Resolve({}, 0, 4, true) == "Waiting", "empty server must wait")
		assert(
			ModeRules.Resolve({ { Id = 1, Choice = nil } }, 1, 4, true) == "Waiting",
			"unselected player must wait"
		)
		assert(
			ModeRules.Resolve({ { Id = 1, Choice = "Solo" } }, 1, 4, true) == "Solo",
			"explicit solo choice should start solo"
		)
		assert(
			ModeRules.Resolve({ { Id = 1, Choice = "Multiplayer" } }, 1, 4, true) == "Waiting",
			"multiplayer cannot start with one player"
		)
	end)

	h:Test("multiplayer waits for the full roster and every player choice", function()
		local three: { ModeRules.Choice } = {
			{ Id = 1, Choice = "Multiplayer" },
			{ Id = 2, Choice = "Multiplayer" },
			{ Id = 3, Choice = "Multiplayer" },
		}
		assert(ModeRules.Resolve(three, 3, 4, true) == "Waiting", "underfilled server must wait")

		local four: { ModeRules.Choice } = {
			{ Id = 1, Choice = "Multiplayer" },
			{ Id = 2, Choice = "Multiplayer" },
			{ Id = 3, Choice = "Multiplayer" },
			{ Id = 4, Choice = "Multiplayer" },
		}
		assert(ModeRules.Resolve(four, 4, 4, true) == "Multiplayer", "four ready players can start")
		four[4].Choice = nil
		assert(
			ModeRules.Resolve(four, 4, 4, true) == "Waiting",
			"an unchosen player must gate the round"
		)
		four[4].Choice = "Solo"
		assert(ModeRules.Resolve(four, 4, 4, true) == "Waiting", "solo cannot mix with multiplayer")
	end)

	h:Test("solo choice is unavailable when disabled or another player joins", function()
		assert(not ModeRules.CanChoose("Solo", 1, false), "disabled solo must not be selectable")
		assert(not ModeRules.CanChoose("Solo", 2, true), "solo must be single-player only")
		assert(ModeRules.CanChoose("Multiplayer", 2, true), "multiplayer is selectable in a group")
		assert(ModeRules.Sanitize("Administrator") == nil, "unknown mode must be rejected")
	end)

	h:Test("solo choice and multiplayer readiness are immediate start decisions", function()
		local soloChoice: { ModeRules.Choice } = { { Id = 1, Choice = "Solo" } }
		assert(
			ModeRules.CanStart(soloChoice, 1, 4, true),
			"a lone explicit solo choice should request round start immediately"
		)
		local multiplayerChoice: { ModeRules.Choice } = {
			{ Id = 1, Choice = "Multiplayer" },
			{ Id = 2, Choice = "Multiplayer" },
			{ Id = 3, Choice = "Multiplayer" },
			{ Id = 4, Choice = "Multiplayer" },
		}
		assert(
			ModeRules.CanStart(multiplayerChoice, 4, 4, true),
			"four ready multiplayer players should request round start immediately"
		)
	end)

	h:Test("mode config matches the server minimum roster", function()
		assert(ModeConfig.MinMultiplayerPlayers == 4, "mode roster should use configured minimum")
		assert(ModeConfig.SoloEnabled, "solo mode should be enabled")
		assert(
			ModeRules.ReadyLabel("Solo", ModeRules.Count({}), 4) == "SOLO · AI stalker is coming",
			"solo status label should explain the AI opponent"
		)
	end)
end
