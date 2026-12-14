--!strict

local AnalyticsEvents = {}

function AnalyticsEvents.Event(name: string, payload: { [string]: any }): { [string]: any }
	return {
		name = name,
		version = 1,
		payload = payload,
	}
end

function AnalyticsEvents.RoundState(
	roundId: number,
	state: string,
	elapsed: number
): { [string]: any }
	return AnalyticsEvents.Event("round_state_changed", {
		roundId = roundId,
		state = state,
		elapsed = elapsed,
	})
end

function AnalyticsEvents.JoinToRound(playerUserId: number, firstRound: boolean): { [string]: any }
	return AnalyticsEvents.Event("join_to_round", {
		playerUserId = playerUserId,
		firstRound = firstRound,
	})
end

return AnalyticsEvents
