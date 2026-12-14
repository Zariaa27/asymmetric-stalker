--!strict

export type MovementSample = {
	Player: Player,
	Position: Vector3,
	Elapsed: number,
	MaxSpeed: number,
}

local MovementAudit = {}

function MovementAudit.IsImpossible(sample: any, previous: any): boolean
	local px = if type(sample.Position) == "table"
		then sample.Position.X or sample.Position.x or 0
		else 0
	local pz = if type(sample.Position) == "table"
		then sample.Position.Z or sample.Position.z or 0
		else 0
	local ox = if type(previous) == "table" then previous.X or previous.x or 0 else 0
	local oz = if type(previous) == "table" then previous.Z or previous.z or 0 else 0
	local dx = px - ox
	local dz = pz - oz
	local displacement = math.sqrt(dx * dx + dz * dz)
	local allowed = sample.MaxSpeed * sample.Elapsed + 6
	return displacement > allowed
end

function MovementAudit.Strike(strikes: number): { StrikeCount: number, Kick: boolean }
	local count = strikes + 1
	return {
		StrikeCount = count,
		Kick = count >= 4,
	}
end

function MovementAudit.AnalyticsEvent(
	player: Player,
	kind: string,
	value: number
): { [string]: any }
	return {
		name = "m2_movement_audit_v1",
		playerUserId = player.UserId,
		kind = kind,
		value = value,
	}
end

return MovementAudit
