--!strict

export type VoteRules = {
	_votes: { [Player]: string },
	_tally: { [string]: number },
	Tally: (self: VoteRules, mapId: string) -> (),
	Choose: (
		self: VoteRules,
		leastPlayed: { [string]: number }?,
		random: ((number, number) -> number)?
	) -> string,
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

function Rules.Choose(
	self: VoteRules,
	leastPlayed: { [string]: number }?,
	random: ((number, number) -> number)?
): string
	local bestCount = -1
	local tied: { string } = {}
	for mapId, count in self._tally do
		if count > bestCount then
			bestCount = count
			tied = { mapId }
		elseif count == bestCount then
			table.insert(tied, mapId)
		end
	end
	if #tied == 0 then
		return ""
	end
	if #tied == 1 then
		return tied[1]
	end

	local least = math.huge
	local leastTied: { string } = {}
	for _, mapId in tied do
		local played = if leastPlayed ~= nil then leastPlayed[mapId] or 0 else 0
		if played < least then
			least = played
			leastTied = { mapId }
		elseif played == least then
			table.insert(leastTied, mapId)
		end
	end
	if #leastTied == 1 then
		return leastTied[1]
	end
	local rng = random or math.random
	return leastTied[rng(1, #leastTied)] or leastTied[1]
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
