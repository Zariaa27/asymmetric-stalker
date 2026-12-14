--!strict

-- Round state payloads shared by the server and future HUD controllers.
export type State =
	"WaitingForPlayers"
	| "Intermission"
	| "LoadingMap"
	| "RoleReveal"
	| "PrepPhase"
	| "HuntPhase"
	| "RoundOver"
	| "Cleanup"

export type Transition = {
	RoundId: number,
	From: State?,
	To: State,
	At: number,
	Reason: string,
}

export type Snapshot = {
	RoundId: number,
	State: State,
	Elapsed: number,
	Duration: number?,
	EndsAt: number?,
	PlayerCount: number,
	ServerTime: number,
}
