--!strict

-- Pure round flow director. The StateMachine and config are injected so Lune can run the
-- complete cycle with a fake clock and roster. Services own players, remotes, and maps.

export type Config = {
	MinPlayers: number,
	Durations: { [string]: number },
	NextState: { [string]: string },
	Transitions: { [string]: { [string]: boolean } },
	HuntDuration: (playerCount: number) -> number,
	CanStart: ((playerCount: number) -> boolean)?,
}

export type Snapshot = {
	RoundId: number,
	State: string,
	Elapsed: number,
	Duration: number?,
	EndsAt: number?,
	PlayerCount: number,
	ServerTime: number,
}

export type Transition = {
	RoundId: number,
	From: string,
	To: string,
	At: number,
	Reason: string,
}

export type Options = {
	Config: Config,
	StateMachine: any,
	Clock: (() -> number)?,
	OnStateChanged: ((snapshot: Snapshot) -> ())?,
}

export type RoundDirector = {
	_machine: any,
	_config: Config,
	_clock: () -> number,
	_roundId: number,
	_playerCount: number,
	_phaseDuration: number?,
	_log: { Transition },
	_onStateChanged: ((snapshot: Snapshot) -> ())?,
	_DurationFor: (self: RoundDirector, state: string) -> number?,
	_CanStart: (self: RoundDirector) -> boolean,
	_Enter: (self: RoundDirector, to: string, reason: string, now: number) -> boolean,
	GetState: (self: RoundDirector) -> string,
	GetRoundId: (self: RoundDirector) -> number,
	GetPlayerCount: (self: RoundDirector) -> number,
	SetPlayerCount: (self: RoundDirector, count: number) -> (),
	Update: (self: RoundDirector, now: number) -> boolean,
	Abort: (self: RoundDirector, reason: string, now: number?) -> boolean,
	EndHunt: (self: RoundDirector, reason: string, now: number?) -> boolean,
	GetSnapshot: (self: RoundDirector, now: number?) -> Snapshot,
	GetLog: (self: RoundDirector) -> { Transition },
}

local RoundDirector = {}
RoundDirector.__index = RoundDirector

function RoundDirector.new(options: Options): RoundDirector
	assert(options.Config.MinPlayers > 0, "RoundDirector.MinPlayers must be positive")

	local clock = options.Clock or os.clock
	local now = clock()
	local director = setmetatable({
		_machine = options.StateMachine.new("WaitingForPlayers", options.Config.Transitions, clock),
		_config = options.Config,
		_clock = clock,
		_roundId = 0,
		_playerCount = 0,
		_phaseDuration = nil,
		_log = {
			{
				RoundId = 0,
				From = "",
				To = "WaitingForPlayers",
				At = now,
				Reason = "init",
			},
		},
		_onStateChanged = options.OnStateChanged,
	}, RoundDirector) :: RoundDirector

	return director
end

function RoundDirector._DurationFor(self: RoundDirector, state: string): number?
	if state == "HuntPhase" then
		return self._config.HuntDuration(self._playerCount)
	end
	return self._config.Durations[state]
end

function RoundDirector._CanStart(self: RoundDirector): boolean
	local predicate = self._config.CanStart
	if predicate ~= nil then
		return predicate(self._playerCount)
	end
	return self._playerCount >= self._config.MinPlayers
end

function RoundDirector._Enter(self: RoundDirector, to: string, reason: string, now: number): boolean
	if not self._machine:CanTransition(to) then
		return false
	end

	local from: string = self._machine:GetState()
	if not self._machine:Transition(to, reason, now) then
		return false
	end

	if to == "LoadingMap" then
		self._roundId += 1
	end
	self._phaseDuration = self:_DurationFor(to)

	table.insert(self._log, {
		RoundId = self._roundId,
		From = from,
		To = to,
		At = now,
		Reason = reason,
	})

	local callback = self._onStateChanged
	if callback ~= nil then
		callback(self:GetSnapshot(now))
	end
	return true
end

function RoundDirector.GetState(self: RoundDirector): string
	return self._machine:GetState()
end

function RoundDirector.GetRoundId(self: RoundDirector): number
	return self._roundId
end

function RoundDirector.GetPlayerCount(self: RoundDirector): number
	return self._playerCount
end

function RoundDirector.SetPlayerCount(self: RoundDirector, count: number)
	self._playerCount = math.max(0, math.floor(count))
end

function RoundDirector.Update(self: RoundDirector, now: number): boolean
	local state: string = self._machine:GetState()

	if state == "WaitingForPlayers" then
		if self:_CanStart() then
			return self:_Enter("Intermission", "minimum players reached", now)
		end
		return false
	end

	if state == "Cleanup" then
		return self:_Enter("WaitingForPlayers", "cleanup complete", now)
	end

	if self._playerCount == 0 then
		return self:_Enter("Cleanup", "empty server", now)
	end

	local duration = self._phaseDuration
	if duration == nil or now - self._machine:GetEnteredAt() < duration then
		return false
	end

	if state == "Intermission" then
		if self:_CanStart() then
			return self:_Enter("LoadingMap", "intermission complete", now)
		end
		return self:_Enter("WaitingForPlayers", "not enough players", now)
	end

	if state == "RoundOver" then
		if self:_CanStart() then
			return self:_Enter("Intermission", "results complete", now)
		end
		return self:_Enter("WaitingForPlayers", "not enough players", now)
	end

	local nextState = self._config.NextState[state]
	if nextState == nil then
		return false
	end
	return self:_Enter(nextState, "phase complete", now)
end

function RoundDirector.Abort(self: RoundDirector, reason: string, now: number?): boolean
	local state: string = self._machine:GetState()
	if state == "WaitingForPlayers" or state == "Cleanup" then
		return false
	end
	return self:_Enter("Cleanup", reason, now or self._clock())
end

function RoundDirector.EndHunt(self: RoundDirector, reason: string, now: number?): boolean
	if self._machine:GetState() ~= "HuntPhase" then
		return false
	end
	return self:_Enter("RoundOver", reason, now or self._clock())
end

function RoundDirector.GetSnapshot(self: RoundDirector, now: number?): Snapshot
	local at = now or self._clock()
	local enteredAt: number = self._machine:GetEnteredAt()
	local duration = self._phaseDuration
	local endsAt: number? = nil
	if duration ~= nil then
		endsAt = enteredAt + duration
	end

	return {
		RoundId = self._roundId,
		State = self._machine:GetState(),
		Elapsed = math.max(0, at - enteredAt),
		Duration = duration,
		EndsAt = endsAt,
		PlayerCount = self._playerCount,
		ServerTime = at,
	}
end

function RoundDirector.GetLog(self: RoundDirector): { Transition }
	return self._log
end

return RoundDirector
