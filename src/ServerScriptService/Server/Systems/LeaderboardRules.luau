--!strict

local LeaderboardRules = {}

function LeaderboardRules.ResetWeek(timestamp: number, resetSeconds: number): number
	return timestamp - (timestamp % resetSeconds)
end

function LeaderboardRules.Sort(entries: { [string]: number }): { { Id: string, Value: number } }
	local sorted: { { Id: string, Value: number } } = {}
	for id, rawValue in entries do
		local value: number = if type(rawValue) == "number" then rawValue else 0
		table.insert(sorted, { Id = id, Value = value })
	end
	table.sort(
		sorted,
		function(a: { Id: string, Value: number }, b: { Id: string, Value: number }): boolean
			if a.Value == b.Value then
				return a.Id < b.Id
			end
			return a.Value > b.Value
		end
	)
	return sorted
end

return LeaderboardRules
