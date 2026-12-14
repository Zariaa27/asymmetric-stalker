--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)

local ShopService = Knit.CreateService({
	Name = "ShopService",
})

local catalog = {
	StandardCrate = { Price = 300, Category = "Crates", Rarity = "Common" },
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
	local economy = Knit.GetService("EconomyService")
	local cost = entry.Price * qty
	if not economy:SpendCoins(player, cost) then
		NetServer.Fire(player, "Shop/Result", { nonce = "", ok = false, itemId = itemId })
		return false
	end

	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Inventory) ~= "table" then
		return false
	end
	if entry.Category == "Crates" then
		data.Inventory.Crates[itemId] = (data.Inventory.Crates[itemId] or 0) + qty
	else
		local category = data.Inventory[entry.Category]
		if type(category) == "table" then
			category[itemId] = true
		end
	end
	NetServer.Fire(player, "Shop/Result", { nonce = "", ok = true, itemId = itemId })
	return true
end

return ShopService
