--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)

local ShopService = Knit.CreateService({
	Name = "ShopService",
})

local catalog = {
	StandardCrate = { Price = 300, Category = "Crates", ItemId = "Standard" },
	BasicTrail = { Price = 150, Category = "Trails", Rarity = "Common" },
	BasicEmote = { Price = 200, Category = "Emotes", Rarity = "Common" },
	BasicNameplate = { Price = 100, Category = "Nameplates", Rarity = "Common" },
}

function ShopService:KnitStart()
	NetServer.On("Shop/Buy", function(player: Player, payload: any)
		if type(payload) ~= "table" then
			return
		end
		self:Buy(player, payload.itemId, payload.qty)
	end)
end

function ShopService:Buy(player: Player, itemId: any, qty: any): boolean
	if type(itemId) ~= "string" or type(qty) ~= "number" then
		return false
	end
	local entry = catalog[itemId]
	if entry == nil then
		return false
	end
	qty = math.clamp(math.floor(qty), 1, 10)
	local cost = entry.Price * qty
	local inventoryId = entry.ItemId or itemId
	local ok = Knit.GetService("PlayerDataService")
		:ApplyPurchase(player, entry.Category, inventoryId, qty, cost)
	NetServer.Fire(player, "Shop/Result", { nonce = "", ok = ok, itemId = itemId })
	return ok
end

return ShopService
