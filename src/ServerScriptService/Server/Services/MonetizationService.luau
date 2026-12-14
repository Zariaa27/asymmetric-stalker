--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local MonetizationConfig = require(ReplicatedStorage.Shared.Config.MonetizationConfig)
local MonetizationRules = require(script.Parent.Parent.Systems.MonetizationRules)

local MonetizationService = Knit.CreateService({
	Name = "MonetizationService",
})

local function products(): { [string]: any }
	return {
		BeNextHunter = MonetizationConfig.Products.BeNextHunter,
		ServerTwoX = MonetizationConfig.Products.ServerTwoX,
		Keys3 = MonetizationConfig.Products.Keys3,
		Keys10 = MonetizationConfig.Products.Keys10,
	}
end

local function passes(): { [string]: any }
	return {
		VIP = MonetizationConfig.Passes.VIP,
		HunterBias = MonetizationConfig.Passes.HunterBias,
		ExtraGadgetSlot = MonetizationConfig.Passes.ExtraGadgetSlot,
		Supporter = MonetizationConfig.Passes.Supporter,
	}
end

function MonetizationService:KnitInit()
	self._trove = Trove.new()
	self._serverTwoXReceiptPending = false
end

function MonetizationService:KnitStart()
	MarketplaceService.ProcessReceipt = function(receiptInfo: any): Enum.ProductPurchaseDecision
		return self:_ProcessReceipt(receiptInfo)
	end

	self._trove:Add(Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(function()
			self:RefreshPasses(player)
		end)
	end))
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			self:RefreshPasses(player)
		end)
	end
end

function MonetizationService:KnitStop()
	self._trove:Clean()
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

	local configuredProducts = products()
	if not MonetizationRules.ValidProductId(productId, configuredProducts) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local productKey: string? = nil
	for key, entry in configuredProducts do
		if entry.ProductId == productId then
			productKey = key
			break
		end
	end
	if productKey == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(playerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local playerData = Knit.GetService("PlayerDataService")
	local isDuplicate = playerData:HasGrantedProductReceipt(player, purchaseId)
	local economy = Knit.GetService("EconomyService")
	local cooldownActive = productKey == "ServerTwoX"
		and (self._serverTwoXReceiptPending or not economy:CanActivateServerTwoX())
	if MonetizationRules.ShouldDeferReceipt(isDuplicate, cooldownActive) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if isDuplicate then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	if productKey == "ServerTwoX" then
		self._serverTwoXReceiptPending = true
	end
	local callSucceeded, granted, status = pcall(function()
		return playerData:GrantProductReceipt(player, purchaseId, productKey)
	end)
	if callSucceeded and granted == true and productKey == "ServerTwoX" and status == "Granted" then
		economy:ActivateServerTwoX()
	end
	if productKey == "ServerTwoX" then
		self._serverTwoXReceiptPending = false
	end
	if not callSucceeded or granted ~= true then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService:RefreshPasses(player: Player)
	local playerData = Knit.GetService("PlayerDataService")
	for passKey, definition in passes() do
		local passId = definition.ProductId
		if type(passId) == "number" and passId > 0 then
			local ok, owned = pcall(
				MarketplaceService.UserOwnsGamePassAsync,
				MarketplaceService,
				player.UserId,
				passId
			)
			if ok and type(owned) == "boolean" then
				playerData:SetOwnedPass(player, passKey, owned)
			end
		end
	end
end

function MonetizationService:HasPass(player: Player, passId: string): boolean
	local passConfig: any = MonetizationConfig.Passes
	if type(passConfig[passId]) ~= "table" or passConfig[passId].ProductId <= 0 then
		return false
	end
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Monetization) ~= "table" then
		return false
	end
	return MonetizationRules.IsOwned(data.Monetization.OwnedPasses, passId)
end

return MonetizationService
