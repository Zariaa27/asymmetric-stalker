--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)

local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local PayoutCalculator = require(script.Parent.Parent.Systems.PayoutCalculator)
local CrateRules = require(script.Parent.Parent.Systems.CrateRules)

local EconomyService = Knit.CreateService({
	Name = "EconomyService",
})

EconomyService.Payout = Signal.new()

function EconomyService:KnitInit()
	self._serverTwoXUntil = 0
	self._nextServerTwoXAt = 0
end

function EconomyService:CanActivateServerTwoX(): boolean
	return os.time() >= self._nextServerTwoXAt
end

function EconomyService:ActivateServerTwoX(): boolean
	local now = os.time()
	if now < self._nextServerTwoXAt then
		return false
	end
	self._serverTwoXUntil = now + EconomyConfig.ServerTwoXDurationSeconds
	self._nextServerTwoXAt = now + EconomyConfig.ServerTwoXCooldownSeconds
	return true
end

function EconomyService:IsServerTwoXActive(): boolean
	return os.time() < self._serverTwoXUntil
end

function EconomyService:KnitStart()
	NetServer.On("Crate/Open", function(player: Player, payload: any)
		if type(payload) == "table" then
			self:OpenCrate(player, payload.crateId, payload.qty)
		end
	end)
end

function EconomyService:GrantCoins(player: Player, amount: number): boolean
	local granted = Knit.GetService("PlayerDataService"):AdjustCoins(player, amount, true)
	if granted then
		NetServer.Fire(player, "Economy/Payout", {
			coins = amount,
			breakdown = { Grant = amount },
		})
	end
	return granted
end

function EconomyService:SpendCoins(player: Player, amount: number): boolean
	return Knit.GetService("PlayerDataService"):AdjustCoins(player, -amount, true)
end

function EconomyService:OpenCrate(player: Player, crateId: any, qty: any): boolean
	if type(crateId) ~= "string" or type(qty) ~= "number" or qty < 1 or qty > 10 then
		return false
	end
	qty = math.floor(qty)
	local drops = {}
	for _ = 1, qty do
		local rarity = CrateRules.Roll(math.random())
		table.insert(drops, CrateRules.SelectItem(rarity))
	end
	local outcomes = Knit.GetService("PlayerDataService"):OpenCrates(player, crateId, drops)
	if outcomes == nil then
		return false
	end
	NetServer.Fire(
		player,
		"Shop/Result",
		{ nonce = "", ok = true, itemId = crateId, outcomes = outcomes }
	)
	return true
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
	local questService = Knit.GetService("QuestService")
	if context.Participation == true then
		questService:RecordEvent(player, "SurviveRounds", 1)
		questService:RecordEvent(player, "WeeklyRounds", 1)
	end
	if type(context.Stun) == "number" and context.Stun > 0 then
		questService:RecordEvent(player, "StunHunter", context.Stun)
	end
	if context.Role == "Hunter" and context.Won == true then
		questService:RecordEvent(player, "WinHunter", 1)
	end
	local playerData = Knit.GetService("PlayerDataService")
	local data = playerData:GetData(player)
	if type(data) == "table" and type(data.Equipped) == "table" then
		local masteryClass = if context.Role == "Hunter"
			then data.Equipped.StalkerClass
			else data.Equipped.HiderClass
		Knit.GetService("MasteryService"):AddXP(player, masteryClass, 100)
	end
	local payoutContext: any = table.clone(context)
	local monetization = Knit.GetService("MonetizationService")
	payoutContext.VIP = monetization:HasPass(player, "VIP")
	payoutContext.ServerTwoX = self:IsServerTwoXActive()
	local payout = PayoutCalculator.Calculate(payoutContext, EconomyConfig)
	if payout > 0 then
		self:GrantCoins(player, payout)
	end
	self.Payout:Fire(player, payout)
	return payout
end

return EconomyService
