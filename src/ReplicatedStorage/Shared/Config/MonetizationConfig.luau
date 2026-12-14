--!strict

local MonetizationConfig = table.freeze({
	Passes = table.freeze({
		VIP = table.freeze({ ProductId = 0, PriceRobux = 499 }),
		HunterBias = table.freeze({ ProductId = 0, PriceRobux = 349 }),
		ExtraGadgetSlot = table.freeze({ ProductId = 0, PriceRobux = 299 }),
		Supporter = table.freeze({ ProductId = 0, PriceRobux = 249 }),
	}),
	Products = table.freeze({
		BeNextHunter = table.freeze({ ProductId = 0, PriceRobux = 99 }),
		ServerTwoX = table.freeze({ ProductId = 0, PriceRobux = 1299 }),
		Keys3 = table.freeze({ ProductId = 0, PriceRobux = 99 }),
		Keys10 = table.freeze({ ProductId = 0, PriceRobux = 279 }),
	}),
})

return MonetizationConfig
