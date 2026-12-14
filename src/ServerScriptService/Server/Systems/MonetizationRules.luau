--!strict

local MonetizationRules = {}

function MonetizationRules.IsOwned(ownedPasses: any, passId: string): boolean
	return type(ownedPasses) == "table" and ownedPasses[passId] == true
end

function MonetizationRules.IsReceiptGranted(grantedIds: any, purchaseId: string): boolean
	return type(grantedIds) == "table" and grantedIds[purchaseId] == true
end

function MonetizationRules.ShouldDeferReceipt(isGranted: boolean, cooldownActive: boolean): boolean
	return not isGranted and cooldownActive
end

function MonetizationRules.MarkReceipt(grantedIds: any, purchaseId: string): boolean
	if type(grantedIds) ~= "table" or type(purchaseId) ~= "string" or purchaseId == "" then
		return false
	end
	if grantedIds[purchaseId] == true then
		return false
	end
	grantedIds[purchaseId] = true
	return true
end

function MonetizationRules.ValidProductId(
	productId: number,
	configuredIds: { [string]: any }
): boolean
	if type(productId) ~= "number" or productId <= 0 then
		return false
	end
	for _, entry in configuredIds do
		if type(entry) == "table" and entry.ProductId == productId then
			return true
		end
	end
	return false
end

return MonetizationRules
