--!strict

-- Headless Studio smoke test. Run through `node scripts/studio-smoke.mjs`.
-- This executes in edit mode against a freshly built place, so it can require the same
-- modules the server uses without starting players or remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local ModeConfig = require(ReplicatedStorage.Shared.Config.ModeConfig)
local HideSpotConfig = require(ReplicatedStorage.Shared.Config.HideSpotConfig)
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
local ModeRules = require(ServerScriptService.Server.Systems.ModeRules)
local HideSpotRules = require(ServerScriptService.Server.Systems.HideSpotRules)
local NpcRigBuilder = require(ServerScriptService.Server.Systems.NpcRigBuilder)
local SoloConfig = require(ReplicatedStorage.Shared.Config.SoloConfig)
local CombatConfig = require(ReplicatedStorage.Shared.Config.CombatConfig)
local HitValidator = require(ServerScriptService.Server.Systems.HitValidator)

local function check(condition: boolean, message: string)
	if not condition then
		error(`STUDIO_SMOKE_FAIL {message}`, 0)
	end
end

local function countLights(root: Instance): number
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("PointLight") or descendant:IsA("SpotLight") then
			count += 1
		end
	end
	return count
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
	local soloChoice: { ModeRules.Choice } = { { Id = 1, Choice = "Solo" } }
	check(
		ModeRules.Resolve(soloChoice, 1, ModeConfig.MinMultiplayerPlayers, true) == "Solo",
		"solo choice should resolve to an active mode"
	)
	check(
		ModeRules.CanStart(soloChoice, 1, ModeConfig.MinMultiplayerPlayers, true),
		"solo choice should satisfy the immediate round-start gate"
	)
	local soloDirector = RoundDirector.new({
		Config = {
			MinPlayers = GameConfig.MinPlayersToStart,
			Durations = RoundConfig.Durations :: { [string]: number },
			NextState = RoundConfig.NextState :: { [string]: string },
			Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
			HuntDuration = RoundConfig.HuntDuration,
			CanStart = function(playerCount: number): boolean
				return playerCount == 1
			end,
		},
		StateMachine = StateMachine,
		Clock = function(): number
			return os.clock()
		end,
	})
	soloDirector:SetPlayerCount(1)
	check(soloDirector:Update(os.clock()), "solo request should start an intermission immediately")
	check(soloDirector:GetState() == "Intermission", "solo request should leave WaitingForPlayers")
	check(
		ModeRules.ReadyLabel("Solo", ModeRules.Count(soloChoice), 4)
			== "SOLO · AI stalker is coming",
		"solo status should broadcast a valid ready label"
	)
	check(
		ModeConfig.MinMultiplayerPlayers == GameConfig.MinPlayersToStart,
		"mode roster must match round minimum"
	)
	check(HideSpotConfig.MaxActivationDistance <= 12, "hide prompt reach should stay local")
	local modeChoices: { ModeRules.Choice } = { { Id = 1, Choice = "Solo" } }
	check(
		ModeRules.Resolve(modeChoices, 1, ModeConfig.MinMultiplayerPlayers, true) == "Solo",
		"solo choice should resolve"
	)
	check(
		HideSpotRules.CanEnter({
			HasCharacter = true,
			Alive = true,
			Hidden = false,
			Role = "Hider",
			Distance = 3,
		}, HideSpotConfig.MaxActivationDistance).Allowed,
		"eligible hider should enter a nearby hiding spot"
	)
	for _, descendant in workspace:GetDescendants() do
		check(
			not (descendant:IsA("Model") and descendant:GetAttribute("IsSoloNpc") == true),
			"solo stalker NPC must not exist in lobby or between rounds"
		)
	end
	local npc = NpcRigBuilder.Build(workspace, CFrame.new(0, 3, 0))
	check(npc:FindFirstChildOfClass("Humanoid") ~= nil, "solo stalker NPC should have a Humanoid")
	check(npc.PrimaryPart ~= nil, "solo stalker NPC should have a root part")
	check(
		npc:GetAttribute("IsSoloNpc") == true,
		"solo stalker NPC should be explicitly identifiable"
	)
	npc:Destroy()
	check(CombatConfig.ClawDamage == 55, "Studio claw damage should be 55")
	check(CombatConfig.ClawConeDegrees == 100, "Studio claw cone should be 100 degrees")
	check(CombatConfig.MorphedPadding == 1.6, "Studio morph padding should be 1.6")
	check(CombatConfig.MaxHealth == 100, "Studio max health should be 100")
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
		local model = geometry:Build(definition, HideSpotConfig)
		model.Parent = workspace
		local audit = MapReadiness.Audit(model, definition, MapConfig)
		print(
			`MAP_AUDIT {definition.Id} parts={audit.PartCount} spawns={audit.SpawnCount} zones={audit.ZoneCount} hideable={audit.HideablePropCount} cover={audit.CoverSpotCount} scripts={audit.UnauthorizedScriptCount} noncollide={audit.NonCollidableCount} unapproved={audit.UnapprovedNonCollidableCount} structuralMiss={audit.NonCollidableStructuralCount} collisionGroups={audit.CollisionGroupMismatchCount} meshCollision={audit.InvalidMeshCollisionCount} duplicates={audit.DuplicateGeometryCount} lights={audit.LightCount} shadowLights={audit.ShadowLightCount} shell={audit.HasFloor}/{audit.HasWalls}/{audit.HasRoof} bounds={audit.HasBounds} lighting={audit.LightingValid}`
		)
		check(audit.Passed, `map readiness/collision/sanitizer audit failed: {audit.MapId}`)
		check(
			audit.PartCount <= MapConfig.MaxPartsPerMap,
			`map {definition.Id} exceeds part budget`
		)
		local decor = model:FindFirstChild("Decor")
		check(decor ~= nil and decor:IsA("Folder"), `map {definition.Id} is missing themed decor`)
		local decorFolder = decor :: Folder
		check(
			decorFolder:GetAttribute("Theme") == definition.Id,
			`map {definition.Id} decor theme mismatch`
		)
		local signatureProps = {
			BlackwoodManor = "ManorDiningTable",
			AbandonedAsylum = "AsylumLocker1_1",
			FloodedCatacombs = "CatacombRubble1",
			FogwoodCamp = "CampSupplyCrate1",
			SilentObservatory = "SurveyConsole-1",
			DrownedCarnival = "FerrisRim1",
			AshenChapel = "ChapelReredos",
			UndergroundStation = "StationRouteBoard",
			RedForest = "RedForestGateLintel",
			DeadMotel = "MotelOfficeAwning",
			SnowboundLaboratory = "LabServiceRail",
			HollowMines = "MinePortalLintel",
		}
		local signatureProp = signatureProps[definition.Id]
		if signatureProp ~= nil then
			check(
				decorFolder:FindFirstChild(signatureProp, true) ~= nil,
				`map {definition.Id} is missing its batch-specific environmental landmark prop`
			)
		end
		check(countLights(model) >= 4, `map {definition.Id} needs practical lights`)
		check(model:FindFirstChild("Ceiling_N", true) ~= nil, `map {definition.Id} needs a ceiling`)
		local firstSpot = model:FindFirstChild("HideSpot_1", true)
		check(
			firstSpot ~= nil and firstSpot:IsA("Model"),
			`map {definition.Id} needs physical hide spots`
		)
		local spotDoor = firstSpot and firstSpot:FindFirstChild("Door", true)
		check(
			spotDoor ~= nil and spotDoor:IsA("BasePart"),
			`map {definition.Id} hide spot needs a door`
		)
		local spotDoorPart: BasePart? = if spotDoor ~= nil and spotDoor:IsA("BasePart")
			then spotDoor
			else nil
		check(
			spotDoorPart ~= nil
				and spotDoorPart.CanCollide
				and spotDoorPart:GetAttribute("Physical") == true,
			`map {definition.Id} hiding door must collide`
		)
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

	-- Ambient presentation: the lobby is rebuilt as a cozy lodge and map loads swap
	-- lighting profiles instead of leaving the world at default brightness.
	local lounge = lobbyModel:FindFirstChild("Lounge")
	check(lounge ~= nil and lounge:IsA("Folder"), "lobby lounge should be built on server start")
	local lobbyAudit = MapReadiness.AuditLobby(lobbyModel, MapConfig)
	print(
		`LOBBY_AUDIT parts={lobbyAudit.PartCount} scripts={lobbyAudit.UnauthorizedScriptCount} noncollide={lobbyAudit.NonCollidableCount} unapproved={lobbyAudit.UnapprovedNonCollidableCount} structuralMiss={lobbyAudit.NonCollidableStructuralCount} collisionGroups={lobbyAudit.CollisionGroupMismatchCount} meshCollision={lobbyAudit.InvalidMeshCollisionCount} duplicates={lobbyAudit.DuplicateGeometryCount} lights={lobbyAudit.LightCount} shadowLights={lobbyAudit.ShadowLightCount} shell={lobbyAudit.HasFloor}/{lobbyAudit.HasBackWall}/{lobbyAudit.HasSideWalls}/{lobbyAudit.HasRoof} boards={lobbyAudit.HasMapVoteBoard}/{lobbyAudit.HasPityBoard}/{lobbyAudit.HasLeaderboardBoard} terminal={lobbyAudit.HasPrivateLobbyTerminal} parkour={lobbyAudit.HasParkour} lighting={lobbyAudit.LightingValid}`
	)
	check(lobbyAudit.Passed, "lobby collision, sanitizer, lighting, and landmark audit failed")
	local loungeFolder = lounge :: Folder
	local backWall = loungeFolder:FindFirstChild("LoungeWallBack")
	local roofPanel = loungeFolder:FindFirstChild("LoungeRoofPanel1")
	check(
		backWall ~= nil and backWall:IsA("BasePart") and backWall.Anchored and backWall.CanCollide,
		"lobby back wall must be present and solid"
	)
	check(
		roofPanel ~= nil
			and roofPanel:IsA("BasePart")
			and roofPanel.Anchored
			and roofPanel.CanCollide,
		"lobby roof must be present and solid"
	)
	local loungeRayParams = RaycastParams.new()
	loungeRayParams.FilterType = Enum.RaycastFilterType.Include
	loungeRayParams.FilterDescendantsInstances = { loungeFolder }
	local wallHit =
		workspace:Raycast(Vector3.new(38, 8, 0), Vector3.new(0, 0, -80), loungeRayParams)
	check(
		wallHit ~= nil and wallHit.Instance == backWall,
		"lobby back wall must block a ray from inside"
	)
	local sideHit = workspace:Raycast(Vector3.new(0, 8, 20), Vector3.new(60, 0, 0), loungeRayParams)
	check(
		sideHit ~= nil and string.find(sideHit.Instance.Name, "LoungeWallSide", 1, true) ~= nil,
		"lobby side wall must block a ray from inside"
	)
	local lobbySign = loungeFolder:FindFirstChild("LobbySign")
	local signSurface = lobbySign and lobbySign:FindFirstChildOfClass("SurfaceGui")
	check(
		signSurface ~= nil and signSurface.Face == Enum.NormalId.Back,
		"lobby title plaque must face into the lounge"
	)
	check(
		lobbySign ~= nil
			and lobbySign:IsA("BasePart")
			and lobbySign.Position.Y > 11
			and lobbySign.Size.Y >= 3.5,
		"lobby title plaque must remain clear of the mantel and chimney"
	)
	local fireplaceChimney = loungeFolder:FindFirstChild("FireplaceChimney")
	check(
		lobbySign ~= nil
			and fireplaceChimney ~= nil
			and lobbySign:IsA("BasePart")
			and fireplaceChimney:IsA("BasePart")
			and math.abs(lobbySign.Position.Z - fireplaceChimney.Position.Z)
				>= fireplaceChimney.Size.Z * 0.5,
		"lobby title plaque must remain visibly separated from the chimney"
	)
	local loveseatBack = loungeFolder:FindFirstChild("Loveseat_Back")
	local loveseatSeat = loungeFolder:FindFirstChild("Loveseat_Seat")
	check(
		loveseatBack ~= nil
			and loveseatBack:IsA("BasePart")
			and loveseatSeat ~= nil
			and loveseatSeat:IsA("BasePart")
			and loveseatBack.Position.X < loveseatSeat.Position.X,
		"lobby loveseat should face the seating area"
	)
	check(loungeFolder:FindFirstChild("FireplaceBody") ~= nil, "lobby fireplace should exist")
	check(loungeFolder:FindFirstChild("Couch_Seat") ~= nil, "lobby couch should exist")
	check(loungeFolder:FindFirstChild("LobbySign") ~= nil, "lobby sign should exist")
	check(countLights(lobbyModel) >= 4, "lobby should have warm practical lights")
	check(
		Lighting:FindFirstChild("AsymmetricStalkerLobbyAtmosphere") ~= nil,
		"lobby atmosphere should be applied on boot"
	)
	check(math.abs(Lighting.ClockTime - 18.2) < 0.05, "lobby should boot at cozy dusk")

	local requiredServices = {
		"PlayerDataService",
		"RoundService",
		"ModeService",
		"HideSpotService",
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
	check(
		netFolderInstance:FindFirstChild("Round/ChooseMode") ~= nil,
		"round mode intent remote should be present"
	)
	check(
		ModeRules.CanStart(soloChoice, 1, ModeConfig.MinMultiplayerPlayers, true),
		"nonce-aware Solo mode intent should satisfy the server round gate"
	)
	check(
		netFolderInstance:FindFirstChild("Hide/Leave") ~= nil,
		"hide leave intent remote should be present"
	)

	local roundService = Knit.GetService("RoundService")
	check(
		roundService:GetState() == "WaitingForPlayers",
		"server should start in WaitingForPlayers without players"
	)
	local modeService = Knit.GetService("ModeService")
	check(modeService:GetMode() == "Waiting", "server must wait for an explicit mode choice")

	-- Exercise the same map path solo rounds use: load, read spawns, then unload.
	local mapService = Knit.GetService("MapService")
	local mapModel = mapService:LoadMap("BlackwoodManor")
	check(mapModel:IsDescendantOf(workspace), "loaded map should be parented to workspace")
	local promptCount = 0
	for _, descendant in mapModel:GetDescendants() do
		if descendant:IsA("ProximityPrompt") then
			promptCount += 1
		end
	end
	check(promptCount >= 8, "loaded map should register open/hide prompts for all four spots")
	check(
		lobbyModel:FindFirstChild("Lounge") == nil,
		"lobby lounge should be parked while a map is loaded"
	)
	local lobbyPark = ServerStorage:FindFirstChild("AsymmetricStalkerLobbyPark")
	check(
		lobbyPark ~= nil and lobbyPark:FindFirstChild("Lounge") ~= nil,
		"parked lounge should live in ServerStorage"
	)
	local decor = mapModel:FindFirstChild("Decor")
	check(decor ~= nil and decor:IsA("Folder"), "loaded map should contain themed decor")
	local decorFolder = decor :: Folder
	check(
		decorFolder:FindFirstChild("ManorFireplace") ~= nil,
		"manor should include its fireplace set piece"
	)
	check(
		mapModel:FindFirstChild("Ceiling_N", true) ~= nil,
		"maps should have a ceiling for lighting"
	)
	check(countLights(mapModel) >= 4, "loaded map should contain practical lights")
	local activeMapAtmosphere = Lighting:FindFirstChild("AsymmetricStalkerMapAtmosphere")
	check(
		activeMapAtmosphere ~= nil and activeMapAtmosphere:IsA("Atmosphere"),
		"map atmosphere should be applied on load"
	)
	local activeAtmosphere = activeMapAtmosphere :: Atmosphere
	local manorProfile = MapCatalog.BlackwoodManor.Lighting
	check(
		math.abs(activeAtmosphere.Density - manorProfile.Density) < 0.001,
		"map atmosphere should use its configured density"
	)
	check(
		math.abs(activeAtmosphere.Offset - manorProfile.Offset) < 0.001,
		"map atmosphere should use its configured offset"
	)
	check(
		math.abs(activeAtmosphere.Haze - manorProfile.Haze) < 0.001,
		"map atmosphere should use its configured haze"
	)
	local mapGrade = Lighting:FindFirstChild("AsymmetricStalkerMapGrade")
	check(
		mapGrade ~= nil and mapGrade:IsA("ColorCorrectionEffect"),
		"map color grade should be applied"
	)
	local mapBloom = Lighting:FindFirstChild("AsymmetricStalkerMapBloom")
	check(mapBloom ~= nil and mapBloom:IsA("BloomEffect"), "map bloom should be applied")
	local mapDof = Lighting:FindFirstChild("AsymmetricStalkerMapDepthOfField")
	check(
		mapDof ~= nil and mapDof:IsA("DepthOfFieldEffect"),
		"subtle map depth-of-field should be applied"
	)
	check(math.abs(Lighting.ClockTime - 0.35) < 0.05, "manor should use its night lighting profile")
	local hunterSpawn = mapService:GetHunterSpawn()
	local safeSpawn = mapService:GetSafeSpawn(nil)
	check((hunterSpawn - safeSpawn).Magnitude > 0, "hunter and safe spawns should be distinct")
	mapService:UnloadMap()
	check(mapModel.Parent == nil, "unloaded map should be removed from workspace")
	check(mapService:GetActiveMap() == nil, "unloaded map should clear active map state")
	check(
		lobbyModel:FindFirstChild("Lounge") ~= nil,
		"lobby lounge should return after the map unloads"
	)
	check(
		lobbyModel:FindFirstChild("Spawn") ~= nil,
		"lobby spawn should return after the map unloads"
	)
	check(
		Lighting:FindFirstChild("AsymmetricStalkerMapAtmosphere") == nil,
		"map lighting should clear on unload"
	)
	check(
		Lighting:FindFirstChild("AsymmetricStalkerLobbyAtmosphere") ~= nil,
		"lobby lighting should return after unload"
	)
	check(math.abs(Lighting.ClockTime - 18.2) < 0.05, "lobby dusk should return after unload")

	-- Client presentation: instantiate the HUD, vote, meta, settings, and tension GUIs
	-- against a throwaway PlayerGui to verify the rounded side-mounted layout exists.
	local StarterPlayer = game:GetService("StarterPlayer")
	local Controllers = StarterPlayer.StarterPlayerScripts.Controllers
	local fakePlayerGui = Instance.new("Folder")
	fakePlayerGui.Name = "StudioSmokePlayerGui"

	local RoundHudController = require(Controllers.RoundHudController)
	local hud = RoundHudController.new(fakePlayerGui)
	local stateCard = hud.Gui:FindFirstChild("StateCard", true)
	check(stateCard ~= nil and stateCard:IsA("Frame"), "HUD should have a rounded state card")
	local stateCardFrame = stateCard :: Frame
	check(
		stateCardFrame:FindFirstChildOfClass("UICorner") ~= nil,
		"HUD state card should be rounded"
	)
	local actionRail = hud.Gui:FindFirstChild("ActionRail", true)
	check(actionRail ~= nil and actionRail:IsA("Frame"), "HUD should have a side action rail")
	local actionRailFrame = actionRail :: Frame
	check(actionRailFrame.AnchorPoint.X == 1, "action rail should anchor to the right edge")
	check(hud.Flashlight.Parent == actionRailFrame, "flashlight should live on the side rail")
	check(hud.Attack.Parent == actionRailFrame, "claw should live on the side rail")

	local FlashlightController = require(Controllers.FlashlightController)
	FlashlightController.SetAvailable(true)
	FlashlightController.SetEnabled(true)
	check(FlashlightController.IsEnabled(), "flashlight should enable during a hunt")
	local rig = workspace:FindFirstChild("AsymmetricStalkerFlashlightRig")
	check(rig ~= nil and rig:IsA("Part"), "flashlight should create a camera rig")
	local rigPart = rig :: Part
	check(rigPart:FindFirstChildOfClass("SpotLight") ~= nil, "flashlight should emit a spotlight")
	FlashlightController.SetAvailable(false)
	check(not FlashlightController.IsEnabled(), "flashlight should disable outside a hunt")
	rigPart:Destroy()

	local LobbyVoteController = require(Controllers.LobbyVoteController)
	local voteGui = LobbyVoteController.new(fakePlayerGui)
	local votePanel = voteGui:FindFirstChild("VotePanel")
	check(votePanel ~= nil and votePanel:IsA("Frame"), "vote panel should exist")
	local votePanelFrame = votePanel :: Frame
	check(votePanelFrame.AnchorPoint.X == 1, "vote panel should anchor to the right side")
	check(votePanelFrame:FindFirstChildOfClass("UICorner") ~= nil, "vote panel should be rounded")
	local voteList = votePanelFrame:FindFirstChild("MapList")
	check(voteList ~= nil, "vote panel should list maps")
	local voteListFrame = voteList :: ScrollingFrame
	check(#voteListFrame:GetChildren() >= 12, "vote panel should list all 12 maps")
	check(
		voteListFrame:FindFirstChildOfClass("UIGridLayout") ~= nil,
		"vote list should use a card grid"
	)

	local MetaController = require(Controllers.MetaController)
	local metaGui = MetaController.new(fakePlayerGui)
	local metaNav = metaGui:FindFirstChild("MetaNav")
	check(metaNav ~= nil and metaNav:IsA("Frame"), "meta menu should exist")
	local metaNavFrame = metaNav :: Frame
	check(metaNavFrame.AnchorPoint.X == 0.5, "meta menu should center itself")
	check(metaNavFrame:FindFirstChild("Shop") ~= nil, "meta menu should expose the shop entry")
	check(
		metaNavFrame:FindFirstChild("Guide") ~= nil,
		"meta menu should expose the onboarding guide"
	)
	check(metaGui:FindFirstChild("MetaMenuToggle") ~= nil, "meta menu needs an explicit toggle")

	local SettingsController = require(Controllers.SettingsController)
	local settingsGui = SettingsController.new(fakePlayerGui)
	local gear = settingsGui:FindFirstChild("SettingsButton")
	check(gear ~= nil and gear:IsA("TextButton"), "settings should expose a side gear button")
	local gearButton = gear :: TextButton
	check(gearButton.AnchorPoint.X == 1, "settings gear should anchor to the right edge")
	local settingsPanel = settingsGui:FindFirstChild("SettingsPanel")
	check(settingsPanel ~= nil and settingsPanel:IsA("Frame"), "settings panel should exist")
	local settingsPanelFrame = settingsPanel :: Frame
	check(settingsPanelFrame:FindFirstChildOfClass("UICorner") ~= nil, "settings should be rounded")
	local closeSettings = settingsPanelFrame:FindFirstChild("Close")
	check(closeSettings ~= nil and closeSettings:IsA("TextButton"), "settings needs a close button")
	local closeSettingsButton = closeSettings :: TextButton
	check(
		closeSettingsButton.Active and closeSettingsButton.Visible,
		"settings close button should be usable"
	)

	local ModeSelectController = require(Controllers.ModeSelectController)
	local modeGui = ModeSelectController.new(fakePlayerGui)
	local modePanel = modeGui:FindFirstChild("ModePanel")
	check(modePanel ~= nil and modePanel:IsA("Frame"), "mode selection panel should exist")
	local modePanelFrame = modePanel :: Frame
	check(modePanelFrame.Visible, "mode selection should be shown before a round begins")
	check(modePanelFrame:FindFirstChild("Solo") ~= nil, "mode selection should offer solo")
	check(
		modePanelFrame:FindFirstChild("Multiplayer") ~= nil,
		"mode selection should offer multiplayer"
	)
	check(
		modePanelFrame:FindFirstChildOfClass("UIScale") ~= nil,
		"mode selection should resize with the viewport"
	)

	local HideSpotController = require(Controllers.HideSpotController)
	local hideGui = HideSpotController.new(fakePlayerGui)
	local hiddenCard = hideGui:FindFirstChild("HiddenCard")
	check(hiddenCard ~= nil and hiddenCard:IsA("Frame"), "hiding UI should include a leave card")
	check(not (hiddenCard :: Frame).Visible, "leave card should be hidden outside a hiding spot")

	local NotifyController = require(Controllers.NotifyController)
	local notifyGui = NotifyController.new(fakePlayerGui)
	check(notifyGui:FindFirstChild("Toast") ~= nil, "server feedback should have a toast surface")

	local TensionController = require(Controllers.TensionController)
	TensionController.Start(fakePlayerGui)
	local tensionGui = fakePlayerGui:FindFirstChild("AsymmetricStalkerTension")
	check(tensionGui ~= nil and tensionGui:IsA("ScreenGui"), "tension vignette should exist")
	local tensionScreen = tensionGui :: ScreenGui
	check(
		tensionScreen:FindFirstChild("TensionTop") ~= nil,
		"tension vignette should have edge gradients"
	)

	fakePlayerGui:Destroy()

	print("STUDIO_SMOKE_OK")
end

local ok, err = pcall(run)
if not ok then
	print(`STUDIO_SMOKE_FAIL {tostring(err)}`)
	error(tostring(err), 0)
end
