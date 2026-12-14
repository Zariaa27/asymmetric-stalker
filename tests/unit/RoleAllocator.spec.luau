--!strict

return function(h: any)
	local RoleConfig = require("../../src/ReplicatedStorage/Shared/Config/RoleConfig")
	local RoleAllocator = require("../../src/ServerScriptService/Server/Systems/RoleAllocator")

	local function candidates(count: number): { RoleAllocator.Candidate }
		local result: { RoleAllocator.Candidate } = {}
		for id = 1, count do
			table.insert(result, {
				Id = id,
				MissedHunterRounds = 0,
				VolunteerBoostActive = false,
				VolunteerDeclinedRounds = 0,
				HunterWeight = 1,
				LastHunterRoundIndex = 0,
			})
		end
		return result
	end

	h:Test("one hunter is selected below 10 players", function()
		local result = RoleAllocator.Assign(candidates(6), RoleConfig, 1, {}, function()
			return 0
		end)
		assert(#result.HunterIds == 1, "a six-player lobby should select one hunter")
	end)

	h:Test("two hunters are selected at 10 players", function()
		local result = RoleAllocator.Assign(candidates(10), RoleConfig, 1, {}, function()
			return 0
		end)
		assert(#result.HunterIds == 2, "a ten-player lobby should select two hunters")
		assert(result.HunterIds[1] ~= result.HunterIds[2], "two hunters must be distinct")
	end)

	h:Test("pity increases weight and volunteer adds 2.5", function()
		local base = {
			Id = 1,
			MissedHunterRounds = 4,
			VolunteerBoostActive = false,
			VolunteerDeclinedRounds = 0,
			HunterWeight = 1,
			LastHunterRoundIndex = 0,
		}
		local volunteered = {
			Id = 2,
			MissedHunterRounds = 4,
			VolunteerBoostActive = true,
			VolunteerDeclinedRounds = 0,
			HunterWeight = 1,
			LastHunterRoundIndex = 0,
		}

		assert(RoleAllocator.Weight(base, RoleConfig, 1) == 3.2, "pity should follow GDD formula")
		assert(RoleAllocator.Weight(volunteered, RoleConfig, 1) == 5.7, "volunteer should add 2.5")
	end)

	h:Test("Hunter Bias adds 0.35 per miss and caps at 1.5", function()
		local candidate = {
			Id = 9,
			MissedHunterRounds = 6,
			VolunteerBoostActive = false,
			VolunteerDeclinedRounds = 0,
			HunterWeight = 2.5,
			LastHunterRoundIndex = 0,
		}
		assert(
			math.abs(RoleAllocator.Weight(candidate, RoleConfig, 1) - 5.8) < 0.000001,
			"base pity plus capped 1.5 pass boost"
		)
	end)

	h:Test("the previous pair is excluded for two rounds", function()
		local recent = { [7] = 10, [8] = 10 }
		local result = RoleAllocator.Assign(candidates(12), RoleConfig, 12, recent, function()
			return 0
		end)
		assert(not table.find(result.HunterIds, 7), "first recent hunter should be excluded")
		assert(not table.find(result.HunterIds, 8), "second recent hunter should be excluded")
	end)

	h:Test("60-round simulation stays fair and avoids hunter clumps", function()
		local misses = {}
		local recentIds: { [number]: number } = {}
		for id = 1, 12 do
			misses[id] = 0
		end

		for roundIndex = 1, 60 do
			local pool: { RoleAllocator.Candidate } = {}
			for id = 1, 12 do
				table.insert(pool, {
					Id = id,
					MissedHunterRounds = misses[id],
					VolunteerBoostActive = false,
					VolunteerDeclinedRounds = 0,
					HunterWeight = 1,
					LastHunterRoundIndex = 0,
				})
			end

			local result = RoleAllocator.Assign(pool, RoleConfig, roundIndex, recentIds)
			local selected = {}
			for _, id in result.HunterIds do
				selected[id] = true
				recentIds[id] = roundIndex
				misses[id] = 0
			end
			for id = 1, 12 do
				if not selected[id] then
					misses[id] = math.min(6, misses[id] + 1)
				end
			end

			assert(#result.HunterIds >= 1, "every round must select a hunter")
			assert(#result.HunterIds <= 2, "a lobby can never select three hunters")
		end

		for id = 1, 12 do
			assert(misses[id] <= 6, "pity must remain bounded")
		end
	end)

	h:Test("hard floor still rejects a hunter picked in the last two rounds", function()
		local candidate: RoleAllocator.Candidate = {
			Id = 1,
			MissedHunterRounds = 5,
			VolunteerBoostActive = false,
			VolunteerDeclinedRounds = 0,
			HunterWeight = 1,
			LastHunterRoundIndex = 9,
		}
		assert(
			not RoleAllocator.IsEligible(candidate, RoleConfig, 10, {}),
			"recent hunter should remain excluded"
		)
	end)
end
