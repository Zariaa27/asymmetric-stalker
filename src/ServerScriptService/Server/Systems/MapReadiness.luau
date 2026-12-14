--!strict

-- Runtime/editor audit for generated map models and the pre-round lobby. The
-- audit is intentionally data-driven so Studio smoke and server map loading use
-- the same collision, content, and bounds rules.

export type LightingCheck = {
	Valid: boolean,
	Errors: { string },
}

export type MapAudit = {
	MapId: string,
	PartCount: number,
	UnauthorizedScriptCount: number,
	NonCollidableCount: number,
	UnapprovedNonCollidableCount: number,
	NonCollidableStructuralCount: number,
	CollisionGroupMismatchCount: number,
	InvalidMeshCollisionCount: number,
	DuplicateGeometryCount: number,
	LightCount: number,
	ShadowLightCount: number,
	SpawnCount: number,
	ZoneCount: number,
	HideablePropCount: number,
	CoverSpotCount: number,
	HasFloor: boolean,
	HasWalls: boolean,
	HasRoof: boolean,
	HasLandmark: boolean,
	HasBounds: boolean,
	LightingValid: boolean,
	MaxPlayers: number,
	Passed: boolean,
}

export type LobbyAudit = {
	PartCount: number,
	UnauthorizedScriptCount: number,
	NonCollidableCount: number,
	UnapprovedNonCollidableCount: number,
	NonCollidableStructuralCount: number,
	CollisionGroupMismatchCount: number,
	InvalidMeshCollisionCount: number,
	DuplicateGeometryCount: number,
	LightCount: number,
	ShadowLightCount: number,
	HasFloor: boolean,
	HasSpawn: boolean,
	HasBackWall: boolean,
	HasSideWalls: boolean,
	HasRoof: boolean,
	HasMapVoteBoard: boolean,
	HasPityBoard: boolean,
	HasLeaderboardBoard: boolean,
	HasPrivateLobbyTerminal: boolean,
	HasParkour: boolean,
	LightingValid: boolean,
	Passed: boolean,
}

local MapReadiness = {}

local APPROVED_NONCOLLISION_REASONS: { [string]: boolean } = {
	Foliage = true,
	Particle = true,
	Decal = true,
	MorphTrigger = true,
}

function MapReadiness.IsApprovedNonCollisionReason(reason: any): boolean
	return type(reason) == "string" and APPROVED_NONCOLLISION_REASONS[reason] == true
end

local function validPoint(point: any): boolean
	return type(point) == "table"
		and type(point.X) == "number"
		and type(point.Y) == "number"
		and type(point.Z) == "number"
		and point.X == point.X
		and point.Y == point.Y
		and point.Z == point.Z
		and math.abs(point.X) < math.huge
		and math.abs(point.Y) < math.huge
		and math.abs(point.Z) < math.huge
end

local function validRgb(value: any): boolean
	return type(value) == "table"
		and type(value.R) == "number"
		and type(value.G) == "number"
		and type(value.B) == "number"
		and value.R >= 0
		and value.R <= 255
		and value.G >= 0
		and value.G <= 255
		and value.B >= 0
		and value.B <= 255
end

function MapReadiness.ValidateLighting(profile: any): LightingCheck
	local errors: { string } = {}
	if type(profile) ~= "table" then
		return { Valid = false, Errors = { "missing profile" } }
	end

	local finiteFields: { [string]: any } = {
		ClockTime = profile.ClockTime,
		Brightness = profile.Brightness,
		FogEnd = profile.FogEnd,
		Density = profile.Density,
		Offset = profile.Offset,
		Haze = profile.Haze,
		Glare = profile.Glare,
		Bloom = profile.Bloom,
		BloomSize = profile.BloomSize,
		BloomThreshold = profile.BloomThreshold,
	}
	for name, value in finiteFields do
		if type(value) == "number" and (value ~= value or math.abs(value) == math.huge) then
			table.insert(errors, `{name} must be finite`)
		end
	end

	if type(profile.ClockTime) ~= "number" or profile.ClockTime < 0 or profile.ClockTime >= 24 then
		table.insert(errors, "ClockTime must be in [0, 24)")
	end
	if
		type(profile.Brightness) ~= "number"
		or profile.Brightness < 0.1
		or profile.Brightness > 6
	then
		table.insert(errors, "Brightness must be in [0.1, 6]")
	end
	if not validRgb(profile.Ambient) then
		table.insert(errors, "Ambient must be an RGB triplet in [0, 255]")
	end
	if not validRgb(profile.Fog) then
		table.insert(errors, "Fog must be an RGB triplet in [0, 255]")
	end
	if not validRgb(profile.AtmosphereColor) then
		table.insert(errors, "AtmosphereColor must be an RGB triplet in [0, 255]")
	end
	if not validRgb(profile.Decay) then
		table.insert(errors, "Decay must be an RGB triplet in [0, 255]")
	end
	if type(profile.FogEnd) ~= "number" or profile.FogEnd < 60 or profile.FogEnd > 1000 then
		table.insert(errors, "FogEnd calibration must be in [60, 1000]")
	end
	if type(profile.Density) ~= "number" or profile.Density < 0 or profile.Density > 1 then
		table.insert(errors, "Atmosphere Density must be in [0, 1]")
	end
	if type(profile.Offset) ~= "number" or profile.Offset < -1 or profile.Offset > 1 then
		table.insert(errors, "Atmosphere Offset must be in [-1, 1]")
	end
	if type(profile.Haze) ~= "number" or profile.Haze < 0 or profile.Haze > 10 then
		table.insert(errors, "Atmosphere Haze must be in [0, 10]")
	end
	if type(profile.Glare) ~= "number" or profile.Glare < 0 or profile.Glare > 10 then
		table.insert(errors, "Atmosphere Glare must be in [0, 10]")
	end
	if type(profile.Bloom) ~= "number" or profile.Bloom < 0 or profile.Bloom > 2 then
		table.insert(errors, "Bloom intensity must be in [0, 2]")
	end
	if type(profile.BloomSize) ~= "number" or profile.BloomSize < 0 or profile.BloomSize > 56 then
		table.insert(errors, "Bloom size must be in [0, 56]")
	end
	if
		type(profile.BloomThreshold) ~= "number"
		or profile.BloomThreshold < 0
		or profile.BloomThreshold > 10
	then
		table.insert(errors, "Bloom threshold must be in [0, 10]")
	end

	local grade = profile.ColorGrade
	if type(grade) ~= "table" then
		table.insert(errors, "missing ColorGrade profile")
	else
		if type(grade.Brightness) ~= "number" or grade.Brightness < -1 or grade.Brightness > 1 then
			table.insert(errors, "ColorGrade Brightness must be in [-1, 1]")
		end
		if type(grade.Contrast) ~= "number" or grade.Contrast < -1 or grade.Contrast > 1 then
			table.insert(errors, "ColorGrade Contrast must be in [-1, 1]")
		end
		if type(grade.Saturation) ~= "number" or grade.Saturation < -1 or grade.Saturation > 1 then
			table.insert(errors, "ColorGrade Saturation must be in [-1, 1]")
		end
		if not validRgb(grade.Tint) then
			table.insert(errors, "ColorGrade Tint must be an RGB triplet in [0, 255]")
		end
	end

	local dof = profile.DepthOfField
	if type(dof) ~= "table" then
		table.insert(errors, "missing mobile-safe DepthOfField profile")
	else
		if
			type(dof.FocusDistance) ~= "number"
			or dof.FocusDistance < 0
			or dof.FocusDistance > 1000
		then
			table.insert(errors, "DepthOfField FocusDistance must be in [0, 1000]")
		end
		if
			type(dof.InFocusRadius) ~= "number"
			or dof.InFocusRadius < 0
			or dof.InFocusRadius > 1000
		then
			table.insert(errors, "DepthOfField InFocusRadius must be in [0, 1000]")
		end
		if
			type(dof.NearIntensity) ~= "number"
			or dof.NearIntensity < 0
			or dof.NearIntensity > 0.2
		then
			table.insert(errors, "DepthOfField NearIntensity must be mobile-safe (0 to 0.2)")
		end
		if type(dof.FarIntensity) ~= "number" or dof.FarIntensity < 0 or dof.FarIntensity > 0.2 then
			table.insert(errors, "DepthOfField FarIntensity must be mobile-safe (0 to 0.2)")
		end
	end

	return { Valid = #errors == 0, Errors = errors }
end

local function isUnauthorizedScript(instance: Instance): boolean
	return instance:IsA("Script") or instance:IsA("LocalScript") or instance:IsA("ModuleScript")
end

local function isStructural(instance: BasePart): boolean
	if instance:GetAttribute("CollisionRole") == "Structural" then
		return true
	end
	local name = string.lower(instance.Name)
	for _, token in
		{ "floor", "wall", "ceiling", "roof", "pillar", "column", "barrier", "spawnlocation" }
	do
		if string.find(name, token, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function auditInstances(model: Model): {
	PartCount: number,
	UnauthorizedScriptCount: number,
	NonCollidableCount: number,
	UnapprovedNonCollidableCount: number,
	NonCollidableStructuralCount: number,
	CollisionGroupMismatchCount: number,
	InvalidMeshCollisionCount: number,
	DuplicateGeometryCount: number,
	LightCount: number,
	ShadowLightCount: number,
}
	local result = {
		PartCount = 0,
		UnauthorizedScriptCount = 0,
		NonCollidableCount = 0,
		UnapprovedNonCollidableCount = 0,
		NonCollidableStructuralCount = 0,
		CollisionGroupMismatchCount = 0,
		InvalidMeshCollisionCount = 0,
		DuplicateGeometryCount = 0,
		LightCount = 0,
		ShadowLightCount = 0,
	}
	local seenGeometry: { [string]: boolean } = {}

	for _, descendant in model:GetDescendants() do
		if isUnauthorizedScript(descendant) then
			result.UnauthorizedScriptCount += 1
		end
		if descendant:IsA("Light") then
			result.LightCount += 1
			if descendant.Shadows then
				result.ShadowLightCount += 1
			end
		end
		if not descendant:IsA("BasePart") then
			continue
		end
		result.PartCount += 1
		local position = descendant.Position
		local size = descendant.Size
		local look = descendant.CFrame.LookVector
		local up = descendant.CFrame.UpVector
		local geometryKey = string.format(
			"%.3f,%.3f,%.3f|%.3f,%.3f,%.3f|%.3f,%.3f,%.3f|%.3f,%.3f,%.3f",
			position.X,
			position.Y,
			position.Z,
			size.X,
			size.Y,
			size.Z,
			look.X,
			look.Y,
			look.Z,
			up.X,
			up.Y,
			up.Z
		)
		if seenGeometry[geometryKey] then
			result.DuplicateGeometryCount += 1
		else
			seenGeometry[geometryKey] = true
		end
		if descendant.CollisionGroup ~= "Default" then
			result.CollisionGroupMismatchCount += 1
		end
		if not descendant.CanCollide then
			result.NonCollidableCount += 1
			local reason = descendant:GetAttribute("CollisionExemptReason")
			if not MapReadiness.IsApprovedNonCollisionReason(reason) then
				result.UnapprovedNonCollidableCount += 1
			end
			if isStructural(descendant) then
				result.NonCollidableStructuralCount += 1
			end
		end
		if descendant:IsA("MeshPart") and descendant.CanCollide then
			if
				descendant.CollisionFidelity
					~= Enum.CollisionFidelity.PreciseConvexDecomposition
				and descendant:GetAttribute("CollisionProxyValidated") ~= true
			then
				result.InvalidMeshCollisionCount += 1
			end
		end
	end

	return result
end

local function countTagged(model: Model, tag: string, collectionService: CollectionService): number
	local count = 0
	for _, descendant in model:GetDescendants() do
		if collectionService:HasTag(descendant, tag) then
			count += 1
		end
	end
	return count
end

function MapReadiness.Audit(model: Model, definition: any, config: any): MapAudit
	local stats = auditInstances(model)
	local collectionService = game:GetService("CollectionService")
	local floor = model:FindFirstChild("Floor")
	local hasFloor = floor ~= nil and floor:IsA("BasePart") and floor.Anchored and floor.CanCollide
	local hasWalls = true
	for _, name in { "Wall_N", "Wall_S", "Wall_E", "Wall_W" } do
		local wall = model:FindFirstChild(name, true)
		if wall == nil or not wall:IsA("BasePart") or not wall.Anchored or not wall.CanCollide then
			hasWalls = false
		end
	end
	local roof = model:FindFirstChild("Ceiling_N", true)
	local skylight = model:FindFirstChild("SkylightGlass", true)
	local hasRoof = roof ~= nil
		and roof:IsA("BasePart")
		and roof.Anchored
		and roof.CanCollide
		and skylight ~= nil
		and skylight:IsA("BasePart")
		and skylight.Anchored
		and skylight.CanCollide
	local tags = config.Tags
	local landmarkCount = countTagged(model, tags.CentralLandmark, collectionService)
	local spawnCount = countTagged(model, tags.MapSpawn, collectionService)
	local zoneCount = countTagged(model, tags.ZoneStage, collectionService)
	local hideableCount = countTagged(model, tags.HideableProp, collectionService)
	local coverCount = countTagged(model, tags.CoverSpot, collectionService)
	local boundsMin = model:GetAttribute("OobMin")
	local boundsMax = model:GetAttribute("OobMax")
	local hasBounds = typeof(boundsMin) == "Vector3"
		and typeof(boundsMax) == "Vector3"
		and validPoint(definition.Bounds.Min)
		and validPoint(definition.Bounds.Max)
		and boundsMin.X == definition.Bounds.Min.X
		and boundsMin.Y == definition.Bounds.Min.Y
		and boundsMin.Z == definition.Bounds.Min.Z
		and boundsMax.X == definition.Bounds.Max.X
		and boundsMax.Y == definition.Bounds.Max.Y
		and boundsMax.Z == definition.Bounds.Max.Z
	local lightingCheck = MapReadiness.ValidateLighting(definition.Lighting)
	local maxPlayers = if type(definition.MaxPlayers) == "number" then definition.MaxPlayers else 0
	local maxParts = if type(config.MaxPartsPerMap) == "number" then config.MaxPartsPerMap else 0
	local passed = stats.PartCount <= maxParts
		and stats.UnauthorizedScriptCount == 0
		and stats.UnapprovedNonCollidableCount == 0
		and stats.NonCollidableStructuralCount == 0
		and stats.CollisionGroupMismatchCount == 0
		and stats.InvalidMeshCollisionCount == 0
		and stats.DuplicateGeometryCount == 0
		and stats.ShadowLightCount <= 1
		and hasFloor
		and hasWalls
		and hasRoof
		and landmarkCount == 1
		and spawnCount == 12
		and zoneCount == 3
		and hideableCount >= 8
		and coverCount >= 8
		and hasBounds
		and lightingCheck.Valid
		and maxPlayers == config.MaxPlayers
		and definition.ZoneStages == config.ZoneStages

	return {
		MapId = tostring(definition.Id or model.Name),
		PartCount = stats.PartCount,
		UnauthorizedScriptCount = stats.UnauthorizedScriptCount,
		NonCollidableCount = stats.NonCollidableCount,
		UnapprovedNonCollidableCount = stats.UnapprovedNonCollidableCount,
		NonCollidableStructuralCount = stats.NonCollidableStructuralCount,
		CollisionGroupMismatchCount = stats.CollisionGroupMismatchCount,
		InvalidMeshCollisionCount = stats.InvalidMeshCollisionCount,
		DuplicateGeometryCount = stats.DuplicateGeometryCount,
		LightCount = stats.LightCount,
		ShadowLightCount = stats.ShadowLightCount,
		SpawnCount = spawnCount,
		ZoneCount = zoneCount,
		HideablePropCount = hideableCount,
		CoverSpotCount = coverCount,
		HasFloor = hasFloor,
		HasWalls = hasWalls,
		HasRoof = hasRoof,
		HasLandmark = landmarkCount == 1,
		HasBounds = hasBounds,
		LightingValid = lightingCheck.Valid,
		MaxPlayers = maxPlayers,
		Passed = passed,
	}
end

function MapReadiness.AuditLobby(model: Model, config: any): LobbyAudit
	local stats = auditInstances(model)
	local spawn = model:FindFirstChild("Spawn")
	local floor = model:FindFirstChild("Floor")
	local lounge = model:FindFirstChild("Lounge")
	local lighting = game:GetService("Lighting")
	local atmosphere = lighting:FindFirstChild("AsymmetricStalkerLobbyAtmosphere")
	local grade = lighting:FindFirstChild("AsymmetricStalkerLobbyGrade")
	local bloom = lighting:FindFirstChild("AsymmetricStalkerLobbyBloom")
	local depthOfField = lighting:FindFirstChild("AsymmetricStalkerLobbyDepthOfField")
	local roof = if lounge ~= nil then lounge:FindFirstChild("LoungeRoofPanel1", true) else nil
	local backWall = if lounge ~= nil then lounge:FindFirstChild("LoungeWallBack", true) else nil
	local sideBack = if lounge ~= nil
		then lounge:FindFirstChild("LoungeWallSideBack", true)
		else nil
	local sideFront = if lounge ~= nil
		then lounge:FindFirstChild("LoungeWallSideFront", true)
		else nil
	local loungeFloor = if lounge ~= nil then lounge:FindFirstChild("LoungeFloor", true) else nil
	local hasFloor = floor ~= nil
		and floor:IsA("BasePart")
		and floor.Anchored
		and floor.CanCollide
		and loungeFloor ~= nil
		and loungeFloor:IsA("BasePart")
		and loungeFloor.Anchored
		and loungeFloor.CanCollide
	local hasBackWall = backWall ~= nil
		and backWall:IsA("BasePart")
		and backWall.Anchored
		and backWall.CanCollide
	local hasSideWalls = sideBack ~= nil
		and sideBack:IsA("BasePart")
		and sideBack.Anchored
		and sideBack.CanCollide
		and sideFront ~= nil
		and sideFront:IsA("BasePart")
		and sideFront.Anchored
		and sideFront.CanCollide
	local hasRoof = roof ~= nil and roof:IsA("BasePart") and roof.Anchored and roof.CanCollide
	local hasVote = lounge ~= nil and lounge:FindFirstChild("MapVoteBoard", true) ~= nil
	local hasPity = lounge ~= nil and lounge:FindFirstChild("PityBoard", true) ~= nil
	local hasLeaderboard = lounge ~= nil and lounge:FindFirstChild("LeaderboardBoard", true) ~= nil
	local hasPrivateTerminal = lounge ~= nil
		and lounge:FindFirstChild("PrivateLobbyTerminal", true) ~= nil
	local hasParkour = lounge ~= nil and lounge:FindFirstChild("ParkourCorner", true) ~= nil
	local lightingValid = lighting.PrioritizeLightingQuality
		and lighting.GlobalShadows
		and atmosphere ~= nil
		and grade ~= nil
		and bloom ~= nil
		and bloom:IsA("BloomEffect")
		and bloom.Intensity >= 0
		and bloom.Intensity <= 2
		and depthOfField ~= nil
		and depthOfField:IsA("DepthOfFieldEffect")
		and depthOfField.NearIntensity <= 0.2
		and depthOfField.FarIntensity <= 0.2
	local maxParts = if type(config.MaxPartsPerLobby) == "number"
		then config.MaxPartsPerLobby
		else 0
	local passed = stats.PartCount <= maxParts
		and stats.UnauthorizedScriptCount == 0
		and stats.UnapprovedNonCollidableCount == 0
		and stats.NonCollidableStructuralCount == 0
		and stats.CollisionGroupMismatchCount == 0
		and stats.InvalidMeshCollisionCount == 0
		and stats.DuplicateGeometryCount == 0
		and stats.ShadowLightCount <= 1
		and hasFloor
		and hasBackWall
		and hasSideWalls
		and spawn ~= nil
		and spawn:IsA("SpawnLocation")
		and hasRoof
		and hasVote
		and hasPity
		and hasLeaderboard
		and hasPrivateTerminal
		and hasParkour
		and lightingValid

	return {
		PartCount = stats.PartCount,
		UnauthorizedScriptCount = stats.UnauthorizedScriptCount,
		NonCollidableCount = stats.NonCollidableCount,
		UnapprovedNonCollidableCount = stats.UnapprovedNonCollidableCount,
		NonCollidableStructuralCount = stats.NonCollidableStructuralCount,
		CollisionGroupMismatchCount = stats.CollisionGroupMismatchCount,
		InvalidMeshCollisionCount = stats.InvalidMeshCollisionCount,
		DuplicateGeometryCount = stats.DuplicateGeometryCount,
		LightCount = stats.LightCount,
		ShadowLightCount = stats.ShadowLightCount,
		HasFloor = hasFloor,
		HasSpawn = spawn ~= nil and spawn:IsA("SpawnLocation"),
		HasBackWall = hasBackWall,
		HasSideWalls = hasSideWalls,
		HasRoof = hasRoof,
		HasMapVoteBoard = hasVote,
		HasPityBoard = hasPity,
		HasLeaderboardBoard = hasLeaderboard,
		HasPrivateLobbyTerminal = hasPrivateTerminal,
		HasParkour = hasParkour,
		LightingValid = lightingValid,
		Passed = passed,
	}
end

function MapReadiness.ConfigurePart(part: BasePart, collidable: boolean)
	part.Anchored = true
	part.CanCollide = collidable
	part.CanQuery = collidable
	part.CanTouch = collidable
	part.CastShadow = true
	part.CollisionGroup = "Default"
	part:SetAttribute("CollisionRole", if collidable then "Structural" else "Detail")
end

return MapReadiness
