--!strict

-- Headless Studio smoke test. Run through `node scripts/studio-smoke.mjs`.
-- This executes in edit mode against a freshly built place, so it can require the same
-- modules the server uses without starting players or remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ProfileConfig = require(ReplicatedStorage.Shared.Config.ProfileConfig)
local CosmeticCatalog = require(ReplicatedStorage.Shared.Config.CosmeticCatalog)
local RoundConfig = require(ReplicatedStorage.Shared.Config.RoundConfig)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local StateMachine = require(ReplicatedStorage.Shared.Util.StateMachine)
local RoleConfig = require(ReplicatedStorage.Shared.Config.RoleConfig)
local RoleAllocator = require(ServerScriptService.Server.Systems.RoleAllocator)
local ProfileSanitizer = require(ServerScriptService.Server.Systems.ProfileSanitizer)
local RoundDirector = require(ServerScriptService.Server.Systems.RoundDirector)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local PlaceholderMap = require(ServerStorage.Maps.Map_Placeholder.MapDef)
local MapCatalog = require(ServerStorage.Maps.MapCatalog)
local MapGeometry = require(ServerScriptService.Server.Systems.MapGeometry)
local MapReadiness = require(ServerScriptService.Server.Systems.MapReadiness)
local NpcRigBuilder = require(ServerScriptService.Server.Systems.NpcRigBuilder)
local SoloConfig = require(ReplicatedStorage.Shared.Config.SoloConfig)
local CombatConfig = require(ReplicatedStorage.Shared.Config.CombatConfig)
local HitValidator = require(ServerScriptService.Server.Systems.HitValidator)

local function check(condition: boolean, message: string)
	if not condition then
		error(`STUDIO_SMOKE_FAIL {message}`, 0)
	end
end

local function newTemplate(): any
	return PlayerData.Template({
		DataVersion = ProfileConfig.DataVersion,
		HiderClass = ProfileConfig.Defaults.HiderClass,
		StalkerClass = ProfileConfig.Defaults.StalkerClass,
	})
end

local function run()
	print("STUDIO_SMOKE_START")
	local lobby = workspace:FindFirstChild("Lobby")
	check(lobby ~= nil and lobby:IsA("Model"), "lobby model should exist for pre-round play")
	local lobbyModel = lobby :: Model
	local lobbySpawn = lobbyModel:FindFirstChild("Spawn")
	check(
		lobbySpawn ~= nil and lobbySpawn:IsA("SpawnLocation"),
		"lobby spawn should be a SpawnLocation"
	)
	local lobbyFloor = lobbyModel:FindFirstChild("Floor")
	check(lobbyFloor ~= nil and lobbyFloor:IsA("BasePart"), "lobby floor should exist")

	check(GameConfig.MinPlayersToStart == 4, "MinPlayersToStart should be 4")
	check(GameConfig.MaxPlayers == 12, "MaxPlayers should be 12")
	check(PlaceholderMap.MaxPlayers == 12, "placeholder map should support 12 players")
	local catalogCount = 0
	for _, definition in MapCatalog do
		catalogCount += 1
		check(definition.MaxPlayers == 12, `map {definition.Id} must support 12 players`)
		check(#definition.SpawnPoints == 12, `map {definition.Id} must have 12 spawns`)
	end
	check(catalogCount == 12, "Studio catalog should contain exactly 12 maps")
	check(SoloConfig.Enabled, "solo mode should be enabled")
	local npc = NpcRigBuilder.Build(workspace, CFrame.new(0, 3, 0))
	check(npc:FindFirstChildOfClass("Humanoid") ~= nil, "solo stalker NPC should have a Humanoid")
	check(npc.PrimaryPart ~= nil, "solo stalker NPC should have a root part")
	npc:Destroy()
	check(CombatConfig.ClawDamage == 55, "Studio claw damage should be 55")
	check(CombatConfig.ClawConeDegrees == 100, "Studio claw cone should be 100 degrees")
	check(CombatConfig.MorphedPadding == 1.6, "Studio morph padding should be 1.6")
	local hitContext: HitValidator.HitContext = {
		Origin = Vector3.zero,
		Forward = Vector3.new(0, 0, -1),
		Target = { Position = Vector3.new(0, 0, -5), Radius = 2, Morphed = false },
		Range = CombatConfig.ClawRange,
		ConeDegrees = CombatConfig.ClawConeDegrees,
		MorphedPadding = CombatConfig.MorphedPadding,
		LineOfSightClear = true,
	}
	check(HitValidator.Validate(hitContext), "Studio front claw should validate")

	-- M1-06 player-ready pass: instantiate every map and audit its full gameplay blockout.
	local geometry = MapGeometry.new()
	for _, definition in MapCatalog do
		local model = geometry:Build(definition)
		model.Parent = workspace
		local audit = MapReadiness.Audit(model, definition)
		check(audit.Passed, `map readiness audit failed: {definition.Id}`)
		check(audit.PartCount <= 700, `map {definition.Id} exceeds 700-part budget`)
		model:Destroy()
	end

	local sanitizer = ProfileSanitizer.new({
		DataVersion = ProfileConfig.DataVersion,
		Limits = ProfileConfig.Bounds,
		Settings = ProfileConfig.Settings,
		Defaults = ProfileConfig.Defaults,
		Catalog = CosmeticCatalog,
		Template = newTemplate,
	})

	-- Persistence: 20 simulated leave/rejoin cycles through ProfileStore.Mock.
	local store = ProfileStore.New("M1_03_StudioSmoke", newTemplate())
	local mock = store.Mock
	local key = `studio-smoke-{os.time()}-{math.random(1, 1_000_000)}`

	for cycle = 1, 20 do
		local profile = mock:StartSessionAsync(key, {
			Cancel = function(): boolean
				return false
			end,
		})
		check(profile ~= nil, `profile load failed on cycle {cycle}`)
		local active: any = profile

		active:Reconcile()
		local data =
			sanitizer:Sanitize(PlayerData.MigrateToCurrent(active.Data, ProfileConfig.DataVersion))
		check(data.Currencies.Coins == cycle - 1, `coins lost before cycle {cycle}`)
		if data.Flags.CreatedAt == 0 then
			data.Flags.CreatedAt = os.time()
		end
		data.Flags.LastSeenAt = os.time()

		data.Currencies.Coins += 1
		data.Inventory.Skins["unknown-studio-smoke-skin"] = true
		active.Data = sanitizer:Sanitize(data)
		check(
			active.Data.Inventory.Skins["unknown-studio-smoke-skin"] == nil,
			"sanitizer kept an unknown skin id"
		)
		active:EndSession()
	end

	local finalProfile = mock:StartSessionAsync(key, {
		Cancel = function(): boolean
			return false
		end,
	})
	check(finalProfile ~= nil, "final profile load failed")
	local finalActive: any = finalProfile
	check(finalActive.Data.Currencies.Coins == 20, "20 cycles did not persist 20 coins")
	finalActive:EndSession()

	-- M1-04: run the complete round cycle with a fake clock and a six-player roster.
	local clock = { now = 0 }
	local changes = {}
	local director = RoundDirector.new({
		Config = {
			MinPlayers = GameConfig.MinPlayersToStart,
			Durations = RoundConfig.Durations :: { [string]: number },
			NextState = RoundConfig.NextState :: { [string]: string },
			Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
			HuntDuration = RoundConfig.HuntDuration,
		},
		StateMachine = StateMachine,
		Clock = function(): number
			return clock.now
		end,
		OnStateChanged = function(snapshot: any)
			table.insert(changes, snapshot)
		end,
	})
	director:SetPlayerCount(6)

	local roundOvers = 0
	local previous = director:GetState()
	local guard = 0
	while roundOvers < 10 and guard < 20_000 do
		director:Update(clock.now)
		local state = director:GetState()
		if state == "RoundOver" and previous ~= "RoundOver" then
			roundOvers += 1
		end
		previous = state
		clock.now += 0.5
		guard += 1
	end

	check(roundOvers == 10, "studio round simulation did not finish 10 rounds")
	check(director:GetRoundId() == 10, "studio round ids did not increment")
	check(#director:GetLog() == 61, "studio state log length mismatch")
	check(#changes == 60, "studio state-change emissions mismatch")
	check(director:GetRoundId() == 10, "studio 10-round soak should reach round 10")

	-- M1-05: verify role allocator at the 12-player boundary in Studio.
	local candidates: { RoleAllocator.Candidate } = {}
	for id = 1, 12 do
		table.insert(candidates, {
			Id = id,
			MissedHunterRounds = id,
			VolunteerBoostActive = id == 1,
			VolunteerDeclinedRounds = 0,
			HunterWeight = 1,
			LastHunterRoundIndex = 0,
		})
	end
	local roleResult = RoleAllocator.Assign(candidates, RoleConfig, 1, {})
	check(#roleResult.HunterIds == 2, "studio should select two hunters at 12 players")

	for _, transition in director:GetLog() do
		check(transition.To ~= "Cleanup", "normal studio rounds entered cleanup")
	end

	-- Runtime assembly: mirror Bootstrap.server so a missing dependency or a failing
	-- KnitInit/KnitStart surfaces here instead of only when a player joins.
	-- KnitStart runs in task.spawn, so capture LogService errors instead of relying on
	-- Knit.Start()'s promise to surface them.
	local LogService = game:GetService("LogService")
	local bootErrors: { string } = {}
	local bootConnection = LogService.MessageOut:Connect(function(message, messageType)
		if messageType == Enum.MessageType.MessageError then
			table.insert(bootErrors, message)
		end
	end)
	local Knit = require(ReplicatedStorage.Packages.Knit)
	local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
	NetServer.Start()
	Knit.AddServices(ServerScriptService.Server.Services)
	local startOk, startErr = pcall(function()
		Knit.Start():await()
	end)
	task.wait(0.5)
	bootConnection:Disconnect()
	check(startOk, `Knit.Start failed: {tostring(startErr)}`)
	check(#bootErrors == 0, `runtime boot errors: {table.concat(bootErrors, " | ")}`)

	local requiredServices = {
		"PlayerDataService",
		"RoundService",
		"MapService",
		"RoleService",
		"VoteService",
		"SoloModeService",
		"CombatService",
		"EconomyService",
		"MonetizationService",
		"QuestService",
		"ShopService",
		"InventoryService",
		"MasteryService",
		"GadgetService",
		"MorphService",
		"AbilityService",
		"NoiseService",
		"ZoneService",
		"AntiCheatService",
		"LifecycleService",
		"LeaderboardService",
		"ModerationService",
		"OnboardingService",
		"PrivateLobbyService",
		"SettingsService",
		"FeatureFlagService",
	}
	for _, name in requiredServices do
		local getOk, service = pcall(function()
			return Knit.GetService(name)
		end)
		check(getOk and service ~= nil, `service {name} did not start`)
	end

	local netFolder = ReplicatedStorage:FindFirstChild("Net")
	check(netFolder ~= nil and netFolder:IsA("Folder"), "Net remotes folder was not created")
	local netFolderInstance = netFolder :: Folder
	check(
		netFolderInstance:FindFirstChild("Combat/Attack") ~= nil,
		"Combat/Attack remote should exist after NetServer.Start"
	)

	local roundService = Knit.GetService("RoundService")
	check(
		roundService:GetState() == "WaitingForPlayers",
		"server should start in WaitingForPlayers without players"
	)

	-- Exercise the same map path solo rounds use: load, read spawns, then unload.
	local mapService = Knit.GetService("MapService")
	local mapModel = mapService:LoadMap("BlackwoodManor")
	check(mapModel:IsDescendantOf(workspace), "loaded map should be parented to workspace")
	local hunterSpawn = mapService:GetHunterSpawn()
	local safeSpawn = mapService:GetSafeSpawn(nil)
	check((hunterSpawn - safeSpawn).Magnitude > 0, "hunter and safe spawns should be distinct")
	mapService:UnloadMap()
	check(mapModel.Parent == nil, "unloaded map should be removed from workspace")
	check(mapService:GetActiveMap() == nil, "unloaded map should clear active map state")

	print("STUDIO_SMOKE_OK")
end

local ok, err = pcall(run)
if not ok then
	print(`STUDIO_SMOKE_FAIL {tostring(err)}`)
	error(tostring(err), 0)
end
