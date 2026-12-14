--!strict

export type TargetBounds = {
	Position: Vector3,
	Radius: number,
	Morphed: boolean,
}

export type HitContext = {
	Origin: Vector3,
	Forward: Vector3,
	Target: TargetBounds,
	Range: number,
	ConeDegrees: number,
	MorphedPadding: number,
	LineOfSightClear: boolean,
}

local HitValidator = {}

local function horizontalDistance(a: Vector3, b: Vector3): number
	local dx = b.X - a.X
	local dz = b.Z - a.Z
	return math.sqrt(dx * dx + dz * dz)
end

function HitValidator.Validate(context: HitContext): boolean
	if not context.LineOfSightClear then
		return false
	end

	local targetRadius = context.Target.Radius
	if context.Target.Morphed then
		targetRadius *= context.MorphedPadding
	end
	local distance = horizontalDistance(context.Origin, context.Target.Position)
	if distance > context.Range + targetRadius then
		return false
	end

	local toTarget = context.Target.Position - context.Origin
	local horizontalTarget = Vector3.new(toTarget.X, 0, toTarget.Z)
	local forward = Vector3.new(context.Forward.X, 0, context.Forward.Z)
	if horizontalTarget.Magnitude <= 0.001 or forward.Magnitude <= 0.001 then
		return false
	end

	local cosine = horizontalTarget.Unit:Dot(forward.Unit)
	local cosineLimit = math.cos(math.rad(context.ConeDegrees * 0.5))
	return cosine >= cosineLimit
end

function HitValidator.IsMorphedPaddingRequired(isMorphed: boolean): boolean
	return isMorphed
end

return HitValidator
