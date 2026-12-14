--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local EconomyLedger = require(script.Parent.Parent.Systems.EconomyLedger)
local PayoutCalculator = require(script.Parent.Parent.Systems.PayoutCalculator)
local CrateRules = require(script.Parent.Parent.Systems.CrateRules)

local EconomyService = Knit.CreateService({
	Name = "EconomyService",
})

EconomyService.Payout = Knit.CreateSignal()

function EconomyService:KnitStart()
	NetServer.On("Crate/Open", function(player: Player, payload: any)
		if type(payload) == "table" then
			self:OpenCrate(player, payload.crateId, payload.qty)
		end
	end)
	NetServer.On("Quest/Claim", function(player: Player, payload: any)
		if type(payload) == "table" then
			self:ClaimQuest(player, payload.questId)
		end
	end)
end

function EconomyService:GrantCoins(player: Player, amount: number): boolean
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Currencies) ~= "table" then
		return false
	end
	local result = EconomyLedger.AddCoins(data.Currencies.Coins, data.Currencies.Shards, amount)
	data.Currencies.Coins = result.Coins
	data.Currencies.Shards = result.Shards
	NetServer.Fire(player, "Economy/Payout", {
		coins = amount,
		breakdown = { Grant = amount },
	})
	return true
end

function EconomyService:SpendCoins(player: Player, amount: number): boolean
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Currencies) ~= "table" then
		return false
	end
	local result = EconomyLedger.SpendCoins(data.Currencies.Coins, data.Currencies.Shards, amount)
	if not result.Conserved then
		return false
	end
	data.Currencies.Coins = result.Coins
	data.Currencies.Shards = result.Shards
	return true
end

function EconomyService:OpenCrate(player: Player, crateId: any, qty: any): boolean
	if type(crateId) ~= "string" or type(qty) ~= "number" or qty < 1 or qty > 10 then
		return false
	end
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Inventory) ~= "table" then
		return false
	end
	local owned = data.Inventory.Crates[crateId] or 0
	qty = math.floor(qty)
	if owned < qty then
		return false
	end
	data.Inventory.Crates[crateId] = owned - qty

	local rarityCounts: { [string]: number } = {}
	for _ = 1, qty do
		local rarity = CrateRules.Roll(math.random())
		rarityCounts[rarity] = (rarityCounts[rarity] or 0) + 1
	end
	for rarity, count in rarityCounts do
		data.Currencies.Shards = EconomyLedger.ClampShards(
			data.Currencies.Shards + CrateRules.DuplicateShards(rarity) * count
		)
	end
	NetServer.Fire(player, "Shop/Result", { nonce = "", ok = true, itemId = crateId })
	return true
end

function EconomyService:ClaimQuest(player: Player, questId: any): boolean
	if type(questId) ~= "string" then
		return false
	end
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Quests) ~= "table" then
		return false
	end
	local quest = data.Quests.Daily[questId] or data.Quests.Weekly[questId]
	if type(quest) ~= "table" or quest.Claimed then
		return false
	end
	quest.Claimed = true
	return self:GrantCoins(player, 60)
end

function EconomyService:AddMastery(player: Player, classId: string, xp: number): boolean
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) ~= "table" or type(data.Mastery) ~= "table" or type(classId) ~= "string" then
		return false
	end
	local mastery = data.Mastery[classId]
	if type(mastery) ~= "table" then
		mastery = { Level = 1, XP = 0 }
		data.Mastery[classId] = mastery
	end
	mastery.XP = math.clamp((mastery.XP or 0) + math.max(0, math.floor(xp)), 0, 1_000_000_000)
	mastery.Level = math.clamp(math.floor(mastery.XP / 100) + 1, 1, 20)
	return true
end

function EconomyService:AwardRound(player: Player, context: any): number
	if type(context) ~= "table" then
		return 0
	end
	local payout =
		PayoutCalculator.Calculate(context, require(ReplicatedStorage.Shared.Config.EconomyConfig))
	if payout > 0 then
		self:GrantCoins(player, payout)
	end
	self.Payout:Fire(player, payout)
	return payout
end

return EconomyService
