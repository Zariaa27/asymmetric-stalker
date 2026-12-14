--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)

local CosmeticCatalog = require(ReplicatedStorage.Shared.Config.CosmeticCatalog)
local ProfileConfig = require(ReplicatedStorage.Shared.Config.ProfileConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local ProfileSanitizer = require(script.Parent.Parent.Systems.ProfileSanitizer)
local EconomyLedger = require(script.Parent.Parent.Systems.EconomyLedger)
local CrateRules = require(script.Parent.Parent.Systems.CrateRules)
local QuestRules = require(script.Parent.Parent.Systems.QuestRules)

type Profile = any

local PlayerDataService = Knit.CreateService({
	Name = "PlayerDataService",
})

PlayerDataService.ProfileLoaded = Signal.new()

local profiles: { [Player]: Profile } = {}
local loading: { [Player]: true } = {}
local leaving: { [Player]: true } = {}

local TEMPLATE_OPTIONS: PlayerData.TemplateOptions = {
	DataVersion = ProfileConfig.DataVersion,
	HiderClass = ProfileConfig.Defaults.HiderClass,
	StalkerClass = ProfileConfig.Defaults.StalkerClass,
}

local function newTemplate(): any
	return PlayerData.Template(TEMPLATE_OPTIONS)
end

local store: any = nil
local activeStore: any = nil

function PlayerDataService:KnitInit()
	self._sanitizer = ProfileSanitizer.new({
		DataVersion = ProfileConfig.DataVersion,
		Limits = ProfileConfig.Bounds,
		Settings = ProfileConfig.Settings,
		Defaults = ProfileConfig.Defaults,
		Catalog = CosmeticCatalog,
		Template = newTemplate,
	})

	store = ProfileStore.New(ProfileConfig.StoreName, newTemplate())
	activeStore = if ProfileConfig.UseMockInStudio and RunService:IsStudio()
		then store.Mock
		else store

	store.OnError:Connect(function(message: string, storeName: string, profileKey: string)
		warn(`[PlayerData] store error on {storeName}/{profileKey}: {message}`)
	end)
end

function PlayerDataService:_Load(player: Player)
	if profiles[player] ~= nil or loading[player] then
		return
	end
	loading[player] = true

	local profile = activeStore:StartSessionAsync(tostring(player.UserId), {
		Cancel = function(): boolean
			return player.Parent == nil or leaving[player] == true
		end,
	})
	loading[player] = nil

	if profile == nil then
		local wasLeaving = leaving[player] == true
		leaving[player] = nil
		if not wasLeaving and player.Parent ~= nil then
			player:Kick("Your data could not be loaded. Please rejoin.")
		end
		return
	end

	-- Nothing may yield between this check and `profiles[player] = profile`.
	if leaving[player] or player.Parent == nil then
		leaving[player] = nil
		profile:EndSession()
		return
	end

	profile:AddUserId(player.UserId)

	profile.OnSessionEnd:Connect(function()
		if profiles[player] == profile then
			profiles[player] = nil
		end

		local wasLeaving = leaving[player] == true
		leaving[player] = nil
		if not wasLeaving and not store.IsClosing and player.Parent ~= nil then
			player:Kick("Your data session ended. Please rejoin.")
		end
	end)

	-- Fill any keys added by newer code, migrate the schema, then rebuild it field by field.
	profile:Reconcile()
	local data = self._sanitizer:Sanitize(
		PlayerData.MigrateToCurrent(profile.Data, ProfileConfig.DataVersion)
	)

	local now = os.time()
	if data.Flags.CreatedAt == 0 then
		data.Flags.CreatedAt = now
	end
	data.Flags.LastSeenAt = now
	profile.Data = data

	profiles[player] = profile
	self.ProfileLoaded:Fire(player, data)
	NetServer.Fire(player, "Profile/Sync", { data = data })
end

function PlayerDataService:_Release(player: Player)
	leaving[player] = true
	local wasLoading = loading[player] == true
	loading[player] = nil

	local profile = profiles[player]
	profiles[player] = nil
	if profile == nil then
		if not wasLoading then
			leaving[player] = nil
		end
		return
	end

	if profile:IsActive() then
		local data = profile.Data
		if type(data) == "table" and type(data.Flags) == "table" then
			data.Flags.LastSeenAt = os.time()
		end
		profile:RemoveUserId(player.UserId)
		profile:EndSession()
	end
end

function PlayerDataService:_Flush()
	local pending = 0
	local deadline = os.clock() + ProfileConfig.ShutdownBudgetSeconds

	for player, profile in profiles do
		profiles[player] = nil
		pending += 1

		local connection: any = nil
		connection = profile.OnLastSave:Connect(function()
			pending -= 1
			if connection ~= nil then
				connection:Disconnect()
			end
		end)

		profile:RemoveUserId(player.UserId)
		if profile:IsActive() then
			profile:EndSession()
		else
			pending -= 1
			if connection ~= nil then
				connection:Disconnect()
			end
		end
	end

	while pending > 0 and os.clock() < deadline do
		task.wait(0.05)
	end

	if pending > 0 then
		warn(`[PlayerData] shutdown flush timed out with {pending} profile(s) pending`)
	end
end

function PlayerDataService:KnitStart()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			self:_Load(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self:_Release(player)
	end)

	for _, player in Players:GetPlayers() do
		task.spawn(function()
			self:_Load(player)
		end)
	end

	game:BindToClose(function()
		self:_Flush()
	end)
end

function PlayerDataService:IsLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function PlayerDataService:AdjustCoins(player: Player, delta: number, saveNow: boolean?): boolean
	local profile = profiles[player]
	if
		profile == nil
		or type(delta) ~= "number"
		or delta ~= delta
		or delta == math.huge
		or delta == -math.huge
	then
		return false
	end
	local data = profile.Data
	if type(data) ~= "table" or type(data.Currencies) ~= "table" then
		return false
	end
	local result
	if delta >= 0 then
		result = EconomyLedger.AddCoins(data.Currencies.Coins, data.Currencies.Shards, delta)
	else
		result = EconomyLedger.SpendCoins(data.Currencies.Coins, data.Currencies.Shards, -delta)
	end
	if not result.Conserved then
		return false
	end
	data.Currencies.Coins = result.Coins
	data.Currencies.Shards = result.Shards
	if saveNow then
		profile:Save()
	end
	NetServer.Fire(player, "Profile/Sync", { data = data })
	return true
end

function PlayerDataService:ApplyPurchase(
	player: Player,
	category: string,
	itemId: string,
	quantity: number,
	cost: number
): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" then
		return false
	end
	local data = profile.Data
	local catalog: any = CosmeticCatalog
	local catalogCategory = catalog[category]
	if type(catalogCategory) ~= "table" or catalogCategory[itemId] ~= true then
		return false
	end
	if
		quantity < 1
		or quantity > 10
		or quantity ~= math.floor(quantity)
		or cost < 0
		or cost ~= math.floor(cost)
	then
		return false
	end
	if category ~= "Crates" and category ~= "Keys" and quantity ~= 1 then
		return false
	end
	local spent = EconomyLedger.SpendCoins(data.Currencies.Coins, data.Currencies.Shards, cost)
	if not spent.Conserved then
		return false
	end
	data.Currencies.Coins = spent.Coins
	if category == "Crates" or category == "Keys" then
		data.Inventory[category][itemId] = (data.Inventory[category][itemId] or 0) + quantity
	else
		data.Inventory[category][itemId] = true
	end
	profile:Save()
	NetServer.Fire(player, "Profile/Sync", { data = data })
	return true
end

function PlayerDataService:OpenCrates(
	player: Player,
	crateId: string,
	drops: { CrateRules.ItemDrop }
): { any }?
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" then
		return nil
	end
	local data = profile.Data
	local count = data.Inventory.Crates[crateId] or 0
	if count < #drops or #drops == 0 then
		return nil
	end
	local cosmeticCatalog: any = CosmeticCatalog
	for _, drop in drops do
		local category = cosmeticCatalog[drop.Category]
		if type(category) ~= "table" or category[drop.Id] ~= true then
			return nil
		end
	end

	data.Inventory.Crates[crateId] = count - #drops
	local outcomes = {}
	for _, drop in drops do
		local inventory = data.Inventory[drop.Category]
		if inventory[drop.Id] == true then
			local shards = CrateRules.DuplicateShards(drop.Rarity)
			data.Currencies.Shards = EconomyLedger.ClampShards(data.Currencies.Shards + shards)
			table.insert(outcomes, { Id = drop.Id, Duplicate = true, Shards = shards })
		else
			inventory[drop.Id] = true
			table.insert(outcomes, { Id = drop.Id, Duplicate = false, Shards = 0 })
		end
	end
	profile:Save()
	NetServer.Fire(player, "Profile/Sync", { data = data })
	return outcomes
end

function PlayerDataService:RefreshQuests(
	player: Player,
	dailyDate: string,
	weeklyDate: string,
	dailyTemplate: { [string]: any },
	weeklyTemplate: { [string]: any }
): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(profile.Data.Quests) ~= "table" then
		return false
	end
	local quests = profile.Data.Quests
	if quests.DailyDate ~= dailyDate then
		quests.DailyDate = dailyDate
		quests.Daily = table.clone(dailyTemplate)
		for questId, quest in quests.Daily do
			quests.Daily[questId] = table.clone(quest)
		end
	end
	if quests.WeeklyDate ~= weeklyDate then
		quests.WeeklyDate = weeklyDate
		quests.Weekly = table.clone(weeklyTemplate)
		for questId, quest in quests.Weekly do
			quests.Weekly[questId] = table.clone(quest)
		end
	end
	return true
end

function PlayerDataService:ProgressQuest(
	player: Player,
	period: string,
	questId: string,
	amount: number
): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(profile.Data.Quests) ~= "table" then
		return false
	end
	local bucket = if period == "Weekly"
		then profile.Data.Quests.Weekly
		else profile.Data.Quests.Daily
	if type(bucket) ~= "table" then
		return false
	end
	local quest = bucket[questId]
	if type(quest) ~= "table" or quest.Claimed == true then
		return false
	end
	quest.Progress = math.max(0, (quest.Progress or 0) + math.max(0, math.floor(amount)))
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:ClaimQuestReward(
	player: Player,
	period: string,
	questId: string,
	target: number,
	rewardCoins: number,
	rewardCrates: number
): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" then
		return false
	end
	local data = profile.Data
	local quests = data.Quests
	local bucket = if period == "Weekly" then quests.Weekly else quests.Daily
	local quest = if type(bucket) == "table" then bucket[questId] else nil
	if
		type(quest) ~= "table"
		or not QuestRules.CanClaim(quest.Progress or 0, target, quest.Claimed == true)
	then
		return false
	end
	quest.Claimed = true
	data.Currencies.Coins = math.clamp(
		data.Currencies.Coins + math.max(0, math.floor(rewardCoins)),
		0,
		ProfileConfig.Bounds.Coins
	)
	if rewardCrates > 0 then
		data.Inventory.Crates.Standard = (data.Inventory.Crates.Standard or 0) + rewardCrates
	end
	profile:Save()
	NetServer.Fire(player, "Profile/Sync", { data = data })
	NetServer.Fire(player, "Economy/Payout", {
		coins = rewardCoins,
		breakdown = { Quest = rewardCoins },
	})
	return true
end

function PlayerDataService:RerollDailyQuest(
	player: Player,
	questId: string,
	replacementId: string,
	replacementTarget: number
): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(profile.Data.Quests) ~= "table" then
		return false
	end
	local daily = profile.Data.Quests.Daily
	local oldQuest = daily[questId]
	if not QuestRules.CanReroll(oldQuest, daily) then
		return false
	end
	if daily[replacementId] ~= nil then
		return false
	end
	daily[questId] = nil
	daily[replacementId] = {
		Progress = 0,
		Claimed = false,
		Rerolled = true,
		Target = math.max(1, math.floor(replacementTarget)),
	}
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:HasGrantedProductReceipt(player: Player, purchaseId: string): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(purchaseId) ~= "string" then
		return false
	end
	local monetization = profile.Data.Monetization
	return type(monetization) == "table"
		and type(monetization.GrantedProductIds) == "table"
		and monetization.GrantedProductIds[purchaseId] == true
end

function PlayerDataService:SetOwnedPass(player: Player, passId: string, owned: boolean): boolean
	local profile = profiles[player]
	if
		profile == nil
		or type(profile.Data) ~= "table"
		or type(profile.Data.Monetization) ~= "table"
	then
		return false
	end
	local passes: any = CosmeticCatalog.Passes
	if passes[passId] ~= true then
		return false
	end
	if owned then
		profile.Data.Monetization.OwnedPasses[passId] = true
	else
		profile.Data.Monetization.OwnedPasses[passId] = nil
	end
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:GrantProductReceipt(
	player: Player,
	purchaseId: string,
	productKey: string
): (boolean, string)
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" then
		return false, "ProfileUnavailable"
	end
	local data = profile.Data
	local monetization = data.Monetization
	if type(monetization) ~= "table" or type(monetization.GrantedProductIds) ~= "table" then
		return false, "MonetizationDataUnavailable"
	end
	if monetization.GrantedProductIds[purchaseId] == true then
		return true, "Duplicate"
	end

	if productKey == "Keys3" then
		data.Inventory.Keys.Standard = (data.Inventory.Keys.Standard or 0) + 3
	elseif productKey == "Keys10" then
		data.Inventory.Keys.Standard = (data.Inventory.Keys.Standard or 0) + 10
	elseif productKey == "BeNextHunter" then
		data.Pity.VolunteerBoostActive = true
	elseif productKey == "ServerTwoX" then
		monetization.LastServerWideEvent = os.time()
	else
		return false, "UnknownProduct"
	end

	monetization.GrantedProductIds[purchaseId] = true
	profile:Save()
	NetServer.Fire(player, "Profile/Sync", { data = data })
	return true, "Granted"
end

function PlayerDataService:UpdateSettings(player: Player, partial: any): boolean
	local profile = profiles[player]
	if
		profile == nil
		or type(partial) ~= "table"
		or type(profile.Data) ~= "table"
		or type(profile.Data.Settings) ~= "table"
	then
		return false
	end
	if type(partial.ReducedGore) == "boolean" then
		profile.Data.Settings.ReducedGore = partial.ReducedGore
	end
	if type(partial.ColorblindMode) == "string" then
		if
			partial.ColorblindMode == "None"
			or partial.ColorblindMode == "Deuteranopia"
			or partial.ColorblindMode == "Protanopia"
			or partial.ColorblindMode == "Tritanopia"
		then
			profile.Data.Settings.ColorblindMode = partial.ColorblindMode
		end
	end
	if type(partial.MobileButtonScale) == "number" then
		profile.Data.Settings.MobileButtonScale = math.clamp(partial.MobileButtonScale, 0.5, 2)
	end
	if type(partial.MusicVolume) == "number" then
		profile.Data.Settings.MusicVolume = math.clamp(partial.MusicVolume, 0, 1)
	end
	if type(partial.SfxVolume) == "number" then
		profile.Data.Settings.SfxVolume = math.clamp(partial.SfxVolume, 0, 1)
	end
	if type(partial.CameraShake) == "number" then
		profile.Data.Settings.CameraShake = math.clamp(partial.CameraShake, 0, 1)
	end
	if partial.SprintMode == "Hold" or partial.SprintMode == "Toggle" then
		profile.Data.Settings.SprintMode = partial.SprintMode
	end
	if type(partial.ShowFps) == "boolean" then
		profile.Data.Settings.ShowFps = partial.ShowFps
	end
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:CompleteTutorial(player: Player): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(profile.Data.Flags) ~= "table" then
		return false
	end
	profile.Data.Flags.TutorialComplete = true
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:SetHiderClass(player: Player, classId: string): boolean
	local profile = profiles[player]
	if
		profile == nil
		or type(profile.Data) ~= "table"
		or type(profile.Data.Equipped) ~= "table"
	then
		return false
	end
	if classId ~= "Mimic" and classId ~= "Sprinter" and classId ~= "Tinkerer" then
		return false
	end
	profile.Data.Equipped.HiderClass = classId
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:SetStalkerClass(player: Player, classId: string): boolean
	local profile = profiles[player]
	if
		profile == nil
		or type(profile.Data) ~= "table"
		or type(profile.Data.Equipped) ~= "table"
	then
		return false
	end
	if classId ~= "Warden" and classId ~= "Stalker" and classId ~= "Puppeteer" then
		return false
	end
	profile.Data.Equipped.StalkerClass = classId
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:SetVolunteerBoost(player: Player, enabled: boolean): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(profile.Data.Pity) ~= "table" then
		return false
	end
	profile.Data.Pity.VolunteerBoostActive = enabled
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

function PlayerDataService:RecordRoundRole(
	player: Player,
	wasHunter: boolean,
	roundIndex: number
): boolean
	local profile = profiles[player]
	if profile == nil or type(profile.Data) ~= "table" or type(profile.Data.Pity) ~= "table" then
		return false
	end
	local pity = profile.Data.Pity
	pity.LastHunterRoundIndex = if wasHunter then roundIndex else pity.LastHunterRoundIndex
	pity.MissedHunterRounds = if wasHunter then 0 else math.min(6, pity.MissedHunterRounds + 1)
	pity.HunterWeight = if wasHunter then 1 else math.min(10, 1 + (0.55 * pity.MissedHunterRounds))
	profile.Data.Stats.HunterRounds += if wasHunter then 1 else 0
	NetServer.Fire(player, "Profile/Sync", { data = profile.Data })
	return true
end

-- Returns the live profile table. Mutating services own writes; callers must not edit it.
function PlayerDataService:GetData(player: Player): any
	local profile = profiles[player]
	if profile == nil then
		return nil
	end
	return profile.Data
end

return PlayerDataService
