--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local MonetizationConfig = require(ReplicatedStorage.Shared.Config.MonetizationConfig)
local MonetizationRules = require(script.Parent.Parent.Systems.MonetizationRules)

local MonetizationService = Knit.CreateService({
	Name = "MonetizationService",
})

function MonetizationService:KnitInit()
	self._processedReceipts = {} :: { [string]: boolean }
end

function MonetizationService:KnitStart()
	MarketplaceService.ProcessReceipt = function(receiptInfo: any): Enum.ProductPurchaseDecision
		return self:_ProcessReceipt(receiptInfo)
	end
end

function MonetizationService:_ProcessReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	if type(receiptInfo) ~= "table" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = receiptInfo.PurchaseId
	local playerId = receiptInfo.PlayerId
	local productId = receiptInfo.ProductId
	if
		type(purchaseId) ~= "string"
		or type(playerId) ~= "number"
		or type(productId) ~= "number"
	then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if self._processedReceipts[purchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local configuredProducts: { [string]: any } = {
		BeNextHunter = MonetizationConfig.Products.BeNextHunter,
		ServerTwoX = MonetizationConfig.Products.ServerTwoX,
		Keys3 = MonetizationConfig.Products.Keys3,
		Keys10 = MonetizationConfig.Products.Keys10,
	}
	if not MonetizationRules.ValidProductId(productId, configuredProducts) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(playerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Monetization) ~= "table" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not MonetizationRules.MarkReceipt(data.Monetization.GrantedProductIds, purchaseId) then
		self._processedReceipts[purchaseId] = true
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	if
		productId == MonetizationConfig.Products.Keys3.ProductId
		and MonetizationConfig.Products.Keys3.ProductId > 0
	then
		data.Inventory.Keys["Standard"] = (data.Inventory.Keys["Standard"] or 0) + 3
	elseif
		productId == MonetizationConfig.Products.Keys10.ProductId
		and MonetizationConfig.Products.Keys10.ProductId > 0
	then
		data.Inventory.Keys["Standard"] = (data.Inventory.Keys["Standard"] or 0) + 10
	elseif
		productId == MonetizationConfig.Products.BeNextHunter.ProductId
		and MonetizationConfig.Products.BeNextHunter.ProductId > 0
	then
		data.Pity.VolunteerBoostActive = true
	elseif
		productId == MonetizationConfig.Products.ServerTwoX.ProductId
		and MonetizationConfig.Products.ServerTwoX.ProductId > 0
	then
		data.Monetization.LastServerWideEvent = os.time()
	end

	self._processedReceipts[purchaseId] = true
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService:HasPass(player: Player, passId: string): boolean
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Monetization) ~= "table" then
		return false
	end
	return MonetizationRules.IsOwned(data.Monetization.OwnedPasses, passId)
end

return MonetizationService
