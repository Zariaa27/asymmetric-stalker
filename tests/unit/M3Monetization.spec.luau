--!strict

return function(h: any)
	local MonetizationRules =
		require("../../src/ServerScriptService/Server/Systems/MonetizationRules")

	h:Test("receipt purchase id is granted exactly once", function()
		local granted = {}
		assert(MonetizationRules.MarkReceipt(granted, "purchase-1"), "first receipt should grant")
		assert(
			not MonetizationRules.MarkReceipt(granted, "purchase-1"),
			"duplicate receipt should not grant"
		)
		assert(
			MonetizationRules.IsReceiptGranted(granted, "purchase-1"),
			"receipt should remain recorded"
		)
	end)

	h:Test("pass ownership is server-side", function()
		assert(MonetizationRules.IsOwned({ VIP = true }, "VIP"), "owned VIP pass should pass")
		assert(
			not MonetizationRules.IsOwned({ VIP = true }, "HunterBias"),
			"unowned pass should fail"
		)
	end)

	h:Test("configured product id validation rejects zero", function()
		assert(not MonetizationRules.ValidProductId(0, {
			Test = { ProductId = 0 },
		}), "zero product id should not be valid")
	end)

	h:Test("unknown receipt product id is rejected", function()
		assert(not MonetizationRules.ValidProductId(12345, {
			Test = { ProductId = 100 },
		}), "unknown product id should not grant")
	end)
end
