--!strict

export type Candidate = {
	Id: number,
	MissedHunterRounds: number,
	VolunteerBoostActive: boolean,
	VolunteerDeclinedRounds: number,
	HunterWeight: number,
	LastHunterRoundIndex: number,
}

export type Result = {
	HunterIds: { number },
	Weights: { [number]: number },
}

local RoleAllocator = {}

local function clamp(value: number, low: number, high: number): number
	return math.clamp(value, low, high)
end

function RoleAllocator.Weight(candidate: Candidate, config: any, _roundIndex: number): number
	local base = 1 + (config.PityPerMiss * candidate.MissedHunterRounds)
	if candidate.VolunteerBoostActive then
		base += config.VolunteerBoost
	end
	if candidate.HunterWeight > 1 then
		base += math.max(0, candidate.HunterWeight - 1)
	end
	return clamp(base, 1, 10)
end

function RoleAllocator.IsEligible(
	candidate: Candidate,
	config: any,
	roundIndex: number,
	recentHunterIds: { [number]: number }
): boolean
	if recentHunterIds[candidate.Id] ~= nil then
		local since = roundIndex - recentHunterIds[candidate.Id]
		if since >= 0 and since <= config.ExcludePartnerRounds then
			return false
		end
	end

	if candidate.MissedHunterRounds >= config.HardFloorMisses then
		if
			candidate.LastHunterRoundIndex > 0
			and roundIndex - candidate.LastHunterRoundIndex <= config.RecentHunterRounds
		then
			return false
		end
		if candidate.VolunteerDeclinedRounds >= config.DeclinedRoundReset then
			return false
		end
	end
	return true
end

function RoleAllocator.Assign(
	candidates: { Candidate },
	config: any,
	roundIndex: number,
	recentHunterIds: { [number]: number },
	random: ((number, number) -> number)?
): Result
	local rng = random or math.random
	local available: { Candidate } = {}
	for _, candidate in candidates do
		if RoleAllocator.IsEligible(candidate, config, roundIndex, recentHunterIds) then
			table.insert(available, candidate)
		end
	end

	if #available == 0 then
		for _, candidate in candidates do
			table.insert(available, candidate)
		end
	end

	local hunterCount = if #candidates >= config.SecondHunterMinPlayers then 2 else 1
	if #available < hunterCount then
		hunterCount = #available
	end

	local hunterIds: { number } = {}
	local weights: { [number]: number } = {}
	for _ = 1, hunterCount do
		local total = 0
		for _, candidate in available do
			total += RoleAllocator.Weight(candidate, config, roundIndex)
		end
		if total <= 0 then
			total = #available
		end

		local roll = rng(0, 1_000_000) / 1_000_000 * total
		local selectedIndex = 1
		local running = 0
		for index, candidate in available do
			running += RoleAllocator.Weight(candidate, config, roundIndex)
			weights[candidate.Id] = RoleAllocator.Weight(candidate, config, roundIndex)
			if running >= roll then
				selectedIndex = index
				break
			end
		end

		local selected = table.remove(available, selectedIndex)
		if selected ~= nil then
			table.insert(hunterIds, selected.Id)
		end
	end

	return { HunterIds = hunterIds, Weights = weights }
end

return RoleAllocator
