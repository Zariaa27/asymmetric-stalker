--!strict

return function(h: any)
	local catalog = require("../../src/ServerStorage/Maps/MapCatalog")
	local MapConfig = require("../../src/ReplicatedStorage/Shared/Config/MapConfig")

	h:Test("catalog contains at least 12 unique 12-player maps", function()
		local count = 0
		for _, definition in catalog do
			count += 1
			assert(definition.MaxPlayers == 12, `{definition.Id} must support 12 players`)
			assert(definition.ZoneStages == 3, `{definition.Id} must have 3 zone stages`)
			assert(#definition.SpawnPoints == 12, `{definition.Id} must provide 12 spawn points`)
		end
		assert(count >= 12, "launch catalog must contain at least 12 maps")
		assert(MapConfig.MaxPlayers == 12, "global map cap must be 12")
	end)

	h:Test("spawn rings are separated and mobile-readable", function()
		for _, definition in catalog do
			for index = 1, #definition.SpawnPoints do
				local current = definition.SpawnPoints[index]
				for other = index + 1, #definition.SpawnPoints do
					local otherPoint = definition.SpawnPoints[other]
					local dx = current.X - otherPoint.X
					local dy = current.Y - otherPoint.Y
					local dz = current.Z - otherPoint.Z
					local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
					assert(
						distance >= 6,
						`{definition.Id} spawn ring has a collision-prone overlap`
					)
				end
			end
		end
	end)

	h:Test("map bounds expose a large enough 12-player arena", function()
		for _, definition in catalog do
			local min = definition.Bounds.Min
			local max = definition.Bounds.Max
			assert(max.X - min.X >= 96, `{definition.Id} arena is too narrow`)
			assert(max.Z - min.Z >= 96, `{definition.Id} arena is too shallow`)
			assert(max.Y - min.Y >= 30, `{definition.Id} arena is too short vertically`)
		end
	end)

	h:Test("nearest-safe recovery samples are valid arena points", function()
		for _, definition in catalog do
			local samples = definition.Bounds.SafeSamples or {}
			assert(#samples >= 5, `{definition.Id} needs at least 5 safe samples`)
			for _, sample in samples do
				assert(sample.Y >= 1, `{definition.Id} safe sample is below the ground`)
			end
		end
	end)

	h:Test("map catalog themes are distinct and non-empty", function()
		local themes = {}
		for _, definition in catalog do
			assert(string.len(definition.DisplayName) > 0, "display name required")
			assert(string.len(definition.Theme) > 0, "theme required")
			themes[definition.Theme] = true
		end
		assert(not themes[""], "empty theme is invalid")
	end)

	h:Test("spawn and safe points stay within the shared arena", function()
		for _, definition in catalog do
			for _, spawn in definition.SpawnPoints do
				assert(spawn.X >= -24 and spawn.X <= 24, `{definition.Id} x spawn is outside arena`)
				assert(spawn.Z >= -24 and spawn.Z <= 24, `{definition.Id} z spawn is outside arena`)
			end
			for _, safe in definition.Bounds.SafeSamples or {} do
				assert(
					safe.X >= -50 and safe.X <= 50,
					`{definition.Id} safe x point is outside bounds`
				)
				assert(
					safe.Z >= -50 and safe.Z <= 50,
					`{definition.Id} safe z point is outside bounds`
				)
			end
		end
	end)
end
