--!strict

-- Round phase timings, legal transitions, and the hunt-duration formula from GDD §1.1/§4.
-- Dependency-free so Lune can test it directly.
local RoundConfig = {
	IntermissionSeconds = 25,
	MapVoteWindowSeconds = 12,
	LoadingMapSeconds = 4,
	RoleRevealSeconds = 5,
	PrepPhaseSeconds = 30,
	HuntBaseSeconds = 180,
	HuntPerExtraPlayerSeconds = 5,
	HuntMaxSeconds = 200,
	RoundOverSeconds = 9,

	PhaseOrder = table.freeze({
		"WaitingForPlayers",
		"Intermission",
		"LoadingMap",
		"RoleReveal",
		"PrepPhase",
		"HuntPhase",
		"RoundOver",
		"Cleanup",
	}),
}

RoundConfig.Durations = table.freeze({
	Intermission = RoundConfig.IntermissionSeconds,
	LoadingMap = RoundConfig.LoadingMapSeconds,
	RoleReveal = RoundConfig.RoleRevealSeconds,
	PrepPhase = RoundConfig.PrepPhaseSeconds,
	RoundOver = RoundConfig.RoundOverSeconds,
	Cleanup = 0,
})

RoundConfig.NextState = table.freeze({
	LoadingMap = "RoleReveal",
	RoleReveal = "PrepPhase",
	PrepPhase = "HuntPhase",
	HuntPhase = "RoundOver",
})

RoundConfig.Transitions = table.freeze({
	WaitingForPlayers = table.freeze({
		Intermission = true,
	}),
	Intermission = table.freeze({
		LoadingMap = true,
		WaitingForPlayers = true,
		Cleanup = true,
	}),
	LoadingMap = table.freeze({
		RoleReveal = true,
		Cleanup = true,
	}),
	RoleReveal = table.freeze({
		PrepPhase = true,
		Cleanup = true,
	}),
	PrepPhase = table.freeze({
		HuntPhase = true,
		Cleanup = true,
	}),
	HuntPhase = table.freeze({
		RoundOver = true,
		Cleanup = true,
	}),
	RoundOver = table.freeze({
		Intermission = true,
		WaitingForPlayers = true,
		Cleanup = true,
	}),
	Cleanup = table.freeze({
		WaitingForPlayers = true,
	}),
})

-- 180s at 8 players, +5s per extra player, capped at 200s.
function RoundConfig.HuntDuration(playerCount: number): number
	local extraPlayers = math.max(0, playerCount - 8)
	return math.min(
		RoundConfig.HuntMaxSeconds,
		RoundConfig.HuntBaseSeconds + RoundConfig.HuntPerExtraPlayerSeconds * extraPlayers
	)
end

return table.freeze(RoundConfig)
