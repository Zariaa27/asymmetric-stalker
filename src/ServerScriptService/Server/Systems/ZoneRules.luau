--!strict

local ZoneRules = {}

function ZoneRules.StageForRemaining(remainingSeconds: number): string
	if remainingSeconds <= 15 then
		return "Stage3"
	elseif remainingSeconds <= 45 then
		return "Stage2"
	end
	return "Stage1"
end

function ZoneRules.IsOutside(position: any, center: any, radius: number): boolean
	if type(position) ~= "table" or type(center) ~= "table" then
		return false
	end
	local px = position.X or position.x or 0
	local pz = position.Z or position.z or 0
	local cx = center.X or center.x or 0
	local cz = center.Z or center.z or 0
	local dx = px - cx
	local dz = pz - cz
	return math.sqrt(dx * dx + dz * dz) > radius
end

function ZoneRules.EscalationForRemaining(remainingSeconds: number): { [string]: boolean }
	return {
		Tightens = remainingSeconds <= 60,
		Stage2 = remainingSeconds <= 45,
		SuddenDeath = remainingSeconds <= 30,
		Stage3 = remainingSeconds <= 15,
	}
end

return ZoneRules
