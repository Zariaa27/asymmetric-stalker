--!strict

export type CrateRoll = {
	Rarity: string,
	Weight: number,
}

export type ItemDrop = {
	Id: string,
	Category: string,
	Rarity: string,
}

local CrateRules = {}

local drops: { ItemDrop } = {
	{ Id = "AshenSurvivor", Category = "Skins", Rarity = "Common" },
	{ Id = "RustedStalker", Category = "Skins", Rarity = "Uncommon" },
	{ Id = "Shiver", Category = "Emotes", Rarity = "Rare" },
	{ Id = "GraveMist", Category = "Trails", Rarity = "Epic" },
	{ Id = "FadedMannequin", Category = "MorphSkins", Rarity = "Legendary" },
}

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
	local roll = math.clamp(math.floor(weight * total), 0, total - 1)
	local running = 0
	for _, entry in odds do
		running += entry.Weight
		if roll < running then
			return entry.Rarity
		end
	end
	return "Common"
end

function CrateRules.SelectItem(rarity: string, randomIndex: number?): ItemDrop
	local candidates: { ItemDrop } = {}
	for _, item in drops do
		if item.Rarity == rarity then
			table.insert(candidates, item)
		end
	end
	if #candidates == 0 then
		return drops[1]
	end
	local index = math.clamp(randomIndex or math.random(1, #candidates), 1, #candidates)
	return candidates[index]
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
