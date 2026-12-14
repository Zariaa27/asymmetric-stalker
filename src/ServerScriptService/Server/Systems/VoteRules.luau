--!strict

export type VoteRules = {
	_votes: { [Player]: string },
	_tally: { [string]: number },
	Tally: (self: VoteRules, mapId: string) -> (),
	Choose: (self: VoteRules) -> string,
	Reset: (self: VoteRules) -> (),
	GetTally: (self: VoteRules) -> { [string]: number },
	HasVoted: (self: VoteRules, player: Player) -> boolean,
	Cast: (
		self: VoteRules,
		player: Player,
		mapId: string,
		allowed: { [string]: boolean },
		leastPlayed: { [string]: number }?
	) -> boolean,
}

local Rules = {}
Rules.__index = Rules

function Rules.new(): VoteRules
	return setmetatable({
		_votes = {} :: { [Player]: string },
		_tally = {} :: { [string]: number },
	}, Rules) :: VoteRules
end

function Rules.Cast(
	self: VoteRules,
	player: Player,
	mapId: string,
	allowed: { [string]: boolean },
	_leastPlayed: { [string]: number }?
): boolean
	if allowed[mapId] ~= true or self._votes[player] ~= nil then
		return false
	end
	self._votes[player] = mapId
	self._tally[mapId] = (self._tally[mapId] or 0) + 1
	return true
end

function Rules.Choose(self: VoteRules): string
	local bestId = ""
	local bestCount = -1
	for mapId, count in self._tally do
		if count > bestCount then
			bestId = mapId
			bestCount = count
		end
	end
	return bestId
end

function Rules.Reset(self: VoteRules)
	table.clear(self._votes)
	table.clear(self._tally)
end

function Rules.GetTally(self: VoteRules): { [string]: number }
	return self._tally
end

function Rules.HasVoted(self: VoteRules, player: Player): boolean
	return self._votes[player] ~= nil
end

return Rules
