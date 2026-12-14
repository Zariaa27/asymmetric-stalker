--!strict

return function(h: any)
	local CrateRules = require("../../src/ServerScriptService/Server/Systems/CrateRules")
	local InventoryRules = require("../../src/ServerScriptService/Server/Systems/InventoryRules")
	local RetentionRules = require("../../src/ServerScriptService/Server/Systems/RetentionRules")

	h:Test("crate odds sum to 100", function()
		local total = 0
		for _, entry in CrateRules.Odds() do
			total += entry.Weight
		end
		assert(total == 100, "crate odds should sum to 100")
	end)

	h:Test("crate rarity rolls stay bounded", function()
		assert(CrateRules.Roll(0) == "Common", "0 should roll common")
		assert(
			CrateRules.Roll(1) == "Common" or CrateRules.Roll(1) == "Legendary",
			"1 should remain bounded"
		)
		assert(CrateRules.DuplicateShards("Legendary") == 160, "legendary duplicate should be 160")
	end)

	h:Test("inventory ownership and equip rules are server-owned", function()
		local data = {
			Inventory = { Skins = { TestSkin = true } },
			Equipped = { HiderSkin = "" },
		}
		assert(
			InventoryRules.IsOwned(data.Inventory, "Skins", "TestSkin"),
			"owned skin should pass"
		)
		assert(InventoryRules.Equip(data, "Skins", "TestSkin"), "owned skin should equip")
		assert(data.Equipped.HiderSkin == "TestSkin", "equip should update server profile")
		assert(not InventoryRules.Equip(data, "Skins", "Missing"), "missing skin should fail")
	end)

	h:Test("UTC, mastery, battle pass, and login rules", function()
		assert(
			string.len(RetentionRules.UtcDate(os.time())) == 10,
			"UTC date should use YYYY-MM-DD"
		)
		assert(RetentionRules.MasteryLevel(1900) == 20, "1900 XP should reach level 20")
		assert(RetentionRules.BattlePassTier(49000) == 50, "49000 XP should reach tier 50")
		assert(RetentionRules.LoginReward(7) == "Crate", "day 7 should grant a crate")
	end)
end
