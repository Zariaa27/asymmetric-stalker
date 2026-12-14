--!strict

export type MapAudit = {
	MapId: string,
	PartCount: number,
	SpawnCount: number,
	ZoneCount: number,
	HasFloor: boolean,
	HasLandmark: boolean,
	MaxPlayers: number,
	Passed: boolean,
}

local MapReadiness = {}

function MapReadiness.Audit(model: Model, definition: any): MapAudit
	local partCount = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			partCount += 1
		end
	end

	local floor = model:FindFirstChild("Floor", true) ~= nil
	local landmark = false
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and string.sub(descendant.Name, 1, 8) == "Landmark" then
			landmark = true
			break
		end
	end
	local spawnCount = type(definition.SpawnPoints) == "table" and #definition.SpawnPoints or 0
	local zoneCount = definition.ZoneStages or 0
	local passed = partCount <= 700
		and floor
		and landmark
		and spawnCount == 12
		and zoneCount == 3
		and definition.MaxPlayers == 12

	return {
		MapId = definition.Id,
		PartCount = partCount,
		SpawnCount = spawnCount,
		ZoneCount = zoneCount,
		HasFloor = floor,
		HasLandmark = landmark,
		MaxPlayers = definition.MaxPlayers,
		Passed = passed,
	}
end

function MapReadiness.ConfigurePart(part: BasePart, collidable: boolean)
	part.Anchored = true
	part.CanCollide = collidable
	part.CanQuery = collidable
	part.CanTouch = collidable
	part.CastShadow = collidable
end

return MapReadiness
