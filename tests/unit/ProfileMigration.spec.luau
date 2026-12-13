--!strict

return function(h: any)
	local ProfileConfig = require("../../src/ReplicatedStorage/Shared/Config/ProfileConfig")
	local PlayerData = require("../../src/ReplicatedStorage/Shared/Types/PlayerData")

	local function newTemplate(): any
		return PlayerData.Template({
			DataVersion = ProfileConfig.DataVersion,
			HiderClass = ProfileConfig.Defaults.HiderClass,
			StalkerClass = ProfileConfig.Defaults.StalkerClass,
		})
	end

	h:Test("template is fresh and current", function()
		local first = newTemplate()
		local second = newTemplate()

		assert(first ~= second, "each template call returns a new table")
		assert(first.Inventory.Skins ~= second.Inventory.Skins, "nested tables are not shared")
		assert(first.DataVersion == ProfileConfig.DataVersion, "template version matches config")
		assert(
			first.Equipped.HiderClass == ProfileConfig.Defaults.HiderClass,
			"hider class uses the default"
		)
	end)

	h:Test("migrations run in order and set the target version", function()
		local calls: { number } = {}
		local migrations: PlayerData.Migrations = {
			[0] = function(data: any): any
				table.insert(calls, 0)
				data.AddedInV1 = true
				return data
			end,
			[1] = function(data: any): any
				table.insert(calls, 1)
				data.AddedInV2 = true
				return data
			end,
		}

		local data = PlayerData.Migrate({ DataVersion = 0 }, 2, migrations)

		assert(data.DataVersion == 2, "target version is applied")
		assert(data.AddedInV1 == true, "v0 to v1 migration ran")
		assert(data.AddedInV2 == true, "v1 to v2 migration ran")
		assert(calls[1] == 0, "first migration runs first")
		assert(calls[2] == 1, "second migration runs second")
	end)

	h:Test("migration stops at the first missing step", function()
		local migrations: PlayerData.Migrations = {
			[0] = function(data: any): any
				data.AddedInV1 = true
				return data
			end,
		}

		local data = PlayerData.Migrate({ DataVersion = 0 }, 5, migrations)

		assert(data.DataVersion == 1, "stops after the last available migration")
		assert(data.AddedInV1 == true, "available migration still ran")
	end)

	h:Test("non-table profiles start from the template", function()
		local data = PlayerData.Migrate(42, ProfileConfig.DataVersion, {})

		assert(type(data) == "table", "migrate returns a table")
		assert(data.DataVersion == ProfileConfig.DataVersion, "template version is current")
		assert(data.Currencies.Coins == 0, "template defaults are present")
	end)

	h:Test("future schema versions are clamped without data loss", function()
		local data = PlayerData.Migrate(
			{ DataVersion = 99, Custom = "kept" },
			ProfileConfig.DataVersion,
			{}
		)

		assert(
			data.DataVersion == ProfileConfig.DataVersion,
			"future version is clamped to current"
		)
		assert(data.Custom == "kept", "existing fields are preserved for the sanitizer")
	end)

	h:Test("a broken migration stops safely", function()
		local migrations: PlayerData.Migrations = {
			[0] = function(_data: any): any
				return "not a table"
			end,
		}

		local data = PlayerData.Migrate({ DataVersion = 0 }, 1, migrations)

		assert(type(data) == "table", "migrate still returns a table")
		assert(data.DataVersion == 0, "version does not advance past a broken step")
	end)

	h:Test("MigrateToCurrent upgrades an unversioned profile", function()
		local data =
			PlayerData.MigrateToCurrent({ Currencies = { Coins = 25 } }, ProfileConfig.DataVersion)

		assert(data.DataVersion == ProfileConfig.DataVersion, "profile is marked current")
		assert(data.Currencies.Coins == 25, "existing fields survive")
	end)
end
