--!strict

-- Guarded finite state machine. Pure: no Roblox APIs and no `script` access, so Lune can
-- drive it with a fake clock. Durations belong to the owner (RoundDirector), not here.

export type GuardTable = { [string]: { [string]: boolean } }

export type Transition = {
	From: string,
	To: string,
	At: number,
	Reason: string,
}

export type StateMachine = {
	_state: string,
	_enteredAt: number,
	_clock: () -> number,
	_guards: GuardTable,
	_log: { Transition },
	GetState: (self: StateMachine) -> string,
	GetEnteredAt: (self: StateMachine) -> number,
	Elapsed: (self: StateMachine, now: number?) -> number,
	CanTransition: (self: StateMachine, to: string) -> boolean,
	Transition: (self: StateMachine, to: string, reason: string?, at: number?) -> boolean,
	GetLog: (self: StateMachine) -> { Transition },
}

local StateMachine = {}
StateMachine.__index = StateMachine

function StateMachine.new(initial: string, guards: GuardTable, clock: (() -> number)?): StateMachine
	assert(guards[initial] ~= nil, `StateMachine: unknown initial state {initial}`)

	local now = if clock ~= nil then clock() else os.clock()
	return setmetatable({
		_state = initial,
		_enteredAt = now,
		_clock = clock or os.clock,
		_guards = guards,
		_log = {
			{ From = "", To = initial, At = now, Reason = "init" },
		},
	}, StateMachine) :: StateMachine
end

function StateMachine.GetState(self: StateMachine): string
	return self._state
end

function StateMachine.GetEnteredAt(self: StateMachine): number
	return self._enteredAt
end

function StateMachine.Elapsed(self: StateMachine, now: number?): number
	local at = now or self._clock()
	return math.max(0, at - self._enteredAt)
end

function StateMachine.CanTransition(self: StateMachine, to: string): boolean
	local allowed = self._guards[self._state]
	return allowed ~= nil and allowed[to] == true
end

function StateMachine.Transition(
	self: StateMachine,
	to: string,
	reason: string?,
	at: number?
): boolean
	if not self:CanTransition(to) then
		return false
	end

	local now = at or self._clock()
	local from = self._state
	self._state = to
	self._enteredAt = now
	table.insert(self._log, {
		From = from,
		To = to,
		At = now,
		Reason = reason or "",
	})
	return true
end

function StateMachine.GetLog(self: StateMachine): { Transition }
	return self._log
end

return StateMachine
