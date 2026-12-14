--!strict

local InventoryRules = {}

function InventoryRules.IsOwned(inventory: any, category: string, itemId: string): boolean
	if type(inventory) ~= "table" then
		return false
	end
	local categoryTable = inventory[category]
	if type(categoryTable) ~= "table" then
		return false
	end
	if categoryTable[itemId] == true then
		return true
	end
	return type(categoryTable[itemId]) == "number" and categoryTable[itemId] > 0
end

function InventoryRules.Equip(data: any, category: string, itemId: string): boolean
	if
		type(data) ~= "table"
		or type(data.Inventory) ~= "table"
		or type(data.Equipped) ~= "table"
	then
		return false
	end
	if not InventoryRules.IsOwned(data.Inventory, category, itemId) then
		return false
	end
	if category == "Skins" then
		data.Equipped.HiderSkin = itemId
		return true
	elseif category == "MorphSkins" then
		data.Equipped.MorphSkin = itemId
		return true
	elseif category == "Trails" then
		data.Equipped.Trail = itemId
		return true
	elseif category == "Emotes" then
		data.Equipped.Emote = itemId
		return true
	elseif category == "Nameplates" then
		data.Equipped.Nameplate = itemId
		return true
	elseif category == "RadioStations" then
		data.Equipped.RadioStation = itemId
		return true
	end
	return false
end

return InventoryRules
