--!strict

export type NoiseEvent = {
	Position: Vector3,
	Radius: number,
	Kind: string,
	OwnerUserId: number,
}

local NoiseBus = {}

function NoiseBus.ProximityTier(distance: number): number
	if distance < 22 then
		return 3
	elseif distance < 40 then
		return 2
	elseif distance < 60 then
		return 1
	end
	return 0
end

function NoiseBus.Emit(event: NoiseEvent): boolean
	if event.Radius <= 0 or event.Radius > 100 then
		return false
	end
	return event.Kind ~= ""
end

return NoiseBus
