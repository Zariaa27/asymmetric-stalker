--!strict

export type LedgerResult = {
	Coins: number,
	Shards: number,
	Conserved: boolean,
}

local EconomyLedger = {}

function EconomyLedger.ClampCoins(value: number): number
	if value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.clamp(math.floor(value), 0, 1_000_000_000)
end

function EconomyLedger.ClampShards(value: number): number
	if value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.clamp(math.floor(value), 0, 10_000_000)
end

function EconomyLedger.AddCoins(coins: number, shards: number, amount: number): LedgerResult
	local nextCoins = EconomyLedger.ClampCoins(coins + amount)
	return {
		Coins = nextCoins,
		Shards = EconomyLedger.ClampShards(shards),
		Conserved = true,
	}
end

function EconomyLedger.SpendCoins(coins: number, shards: number, amount: number): LedgerResult
	local cost = EconomyLedger.ClampCoins(amount)
	if cost > EconomyLedger.ClampCoins(coins) then
		return {
			Coins = EconomyLedger.ClampCoins(coins),
			Shards = EconomyLedger.ClampShards(shards),
			Conserved = false,
		}
	end
	return {
		Coins = EconomyLedger.ClampCoins(coins - cost),
		Shards = EconomyLedger.ClampShards(shards),
		Conserved = true,
	}
end

function EconomyLedger.ConvertDuplicate(shards: number, rarity: string): number
	local amount = 0
	if rarity == "Common" then
		amount = 10
	elseif rarity == "Uncommon" then
		amount = 20
	elseif rarity == "Rare" then
		amount = 40
	elseif rarity == "Epic" then
		amount = 80
	elseif rarity == "Legendary" then
		amount = 160
	end
	return EconomyLedger.ClampShards(shards + amount)
end

return EconomyLedger
