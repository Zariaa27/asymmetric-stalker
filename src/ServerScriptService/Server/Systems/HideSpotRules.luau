--!strict

-- Pure eligibility rules for entering a hiding spot. Roblox enforces the prompt
-- distance; this keeps the server-side decision deterministic and testable.

export type Candidate = {
	HasCharacter: boolean,
	Alive: boolean,
	Hidden: boolean,
	Role: string?,
	Distance: number,
}

export type Result = {
	Allowed: boolean,
	Reason: string?,
}

local HideSpotRules = {}

function HideSpotRules.CanEnter(candidate: Candidate, maxDistance: number): Result
	if not candidate.HasCharacter then
		return { Allowed = false, Reason = "No character to hide" }
	end
	if candidate.Role ~= "Hider" then
		return { Allowed = false, Reason = "Only hiders can use hiding spots" }
	end
	if not candidate.Alive then
		return { Allowed = false, Reason = "You cannot hide right now" }
	end
	if candidate.Hidden then
		return { Allowed = false, Reason = "You are already hidden" }
	end
	if candidate.Distance > maxDistance then
		return { Allowed = false, Reason = "Move closer to the hiding spot" }
	end
	return { Allowed = true, Reason = nil }
end

function HideSpotRules.PromptText(hidden: boolean, kind: string): string
	if hidden then
		return "Leave"
	end
	return if kind ~= "" then `Hide in {kind}` else "Hide"
end

function HideSpotRules.RestingPromptText(open: boolean): string
	return if open then "Close" else "Open"
end

return HideSpotRules
