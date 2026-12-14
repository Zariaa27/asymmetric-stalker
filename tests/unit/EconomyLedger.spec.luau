--!strict

return function(h: any)
	local EconomyLedger = require("../../src/ServerScriptService/Server/Systems/EconomyLedger")

	h:Test("coin and shard additions preserve conservation", function()
		local result = EconomyLedger.AddCoins(250, 10, 300)
		assert(result.Coins == 550 and result.Shards == 10, "addition should update coins only")
		assert(result.Conserved, "conservation should remain true")
	end)

	h:Test("spending rejects insufficient balances", function()
		local result = EconomyLedger.SpendCoins(100, 10, 300)
		assert(result.Coins == 100, "balance should not go negative")
		assert(not result.Conserved, "insufficient spend should fail")
	end)

	h:Test("1000 transactions conserve net balances", function()
		local coins = 250
		local shards = 0
		for index = 1, 1000 do
			local added = EconomyLedger.AddCoins(coins, shards, if index % 2 == 0 then 10 else 20)
			coins = added.Coins
			if index % 10 == 0 then
				local spent = EconomyLedger.SpendCoins(coins, shards, 300)
				if spent.Conserved then
					coins = spent.Coins
				end
			end
			assert(coins >= 0 and coins <= 1_000_000_000, "coin balance must stay bounded")
		end
	end)

	h:Test("duplicate conversion uses rarity shard values", function()
		assert(EconomyLedger.ConvertDuplicate(0, "Common") == 10, "common duplicate should add 10")
		assert(
			EconomyLedger.ConvertDuplicate(0, "Legendary") == 160,
			"legendary duplicate should add 160"
		)
	end)
end
