--!strict

export type CrateRoll = {
	Rarity: string,
	Weight: number,
}

local CrateRules = {}

function CrateRules.Odds(): { CrateRoll }
	return {
		{ Rarity = "Common", Weight = 50 },
		{ Rarity = "Uncommon", Weight = 27 },
		{ Rarity = "Rare", Weight = 15 },
		{ Rarity = "Epic", Weight = 6 },
		{ Rarity = "Legendary", Weight = 2 },
	}
end

function CrateRules.Roll(weight: number): string
	local odds = CrateRules.Odds()
	local total = 0
	for _, entry in odds do
		total += entry.Weight
	end
	local roll = math.clamp(math.floor(weight * total), 0, total)
	local running = 0
	for _, entry in odds do
		running += entry.Weight
		if roll <= running then
			return entry.Rarity
		end
	end
	return "Common"
end

function CrateRules.DuplicateShards(rarity: string): number
	if rarity == "Legendary" then
		return 160
	elseif rarity == "Epic" then
		return 80
	elseif rarity == "Rare" then
		return 40
	elseif rarity == "Uncommon" then
		return 20
	end
	return 10
end

return CrateRules
