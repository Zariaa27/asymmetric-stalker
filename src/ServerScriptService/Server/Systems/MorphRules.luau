--!strict

export type MorphContext = {
	InWorkspace: boolean,
	Tagged: boolean,
	Claimed: boolean,
	Distance: number,
	LineOfSightClear: boolean,
	Width: number,
	Height: number,
	Depth: number,
}

local MorphRules = {}

function MorphRules.CanMorph(context: MorphContext): boolean
	if not context.InWorkspace or not context.Tagged or context.Claimed then
		return false
	end
	if context.Distance > 14 or not context.LineOfSightClear then
		return false
	end
	return context.Width <= 12 and context.Height <= 12 and context.Depth <= 12
end

return MorphRules
