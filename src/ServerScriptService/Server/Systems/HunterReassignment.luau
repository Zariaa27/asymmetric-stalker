--!strict

export type Candidate = {
	UserId: number,
	MissedHunterRounds: number,
	Alive: boolean,
	Spectator: boolean,
}

local HunterReassignment = {}

function HunterReassignment.IsTwoHunterLobby(playerCount: number): boolean
	return playerCount >= 10
end

function HunterReassignment.SelectReplacement(candidates: { Candidate }): Candidate?
	local best: Candidate? = nil
	for _, candidate in candidates do
		if candidate.Alive and not candidate.Spectator then
			if best == nil or candidate.MissedHunterRounds > best.MissedHunterRounds then
				best = candidate
			end
		end
	end
	return best
end

function HunterReassignment.GraceSeconds(phase: string): number
	if phase == "PrepPhase" then
		return 10
	elseif phase == "HuntPhase" then
		return 20
	end
	return 0
end

return HunterReassignment
