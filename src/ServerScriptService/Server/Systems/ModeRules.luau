--!strict

-- Pure game-mode rules. Dependency-free so Lune covers the full decision table:
-- which choices are legal, what counts as ready, and whether a round may start.

export type Choice = {
	Id: number,
	Choice: string?,
}

export type Counts = {
	Multiplayer: number,
	Solo: number,
	Unchosen: number,
}

local ModeRules = {}

function ModeRules.Sanitize(value: any): string?
	if value == "Solo" or value == "Multiplayer" then
		return value
	end
	return nil
end

function ModeRules.CanChoose(choice: string, playerCount: number, soloEnabled: boolean): boolean
	if choice == "Multiplayer" then
		return playerCount >= 1
	end
	if choice == "Solo" then
		return soloEnabled and playerCount == 1
	end
	return false
end

function ModeRules.Count(choices: { Choice }): Counts
	local counts: Counts = {
		Multiplayer = 0,
		Solo = 0,
		Unchosen = 0,
	}
	for _, item in choices do
		if item.Choice == "Multiplayer" then
			counts.Multiplayer += 1
		elseif item.Choice == "Solo" then
			counts.Solo += 1
		else
			counts.Unchosen += 1
		end
	end
	return counts
end

function ModeRules.Resolve(
	choices: { Choice },
	playerCount: number,
	minMultiplayerPlayers: number,
	soloEnabled: boolean
): string
	if playerCount <= 0 or #choices ~= playerCount then
		return "Waiting"
	end

	if playerCount == 1 then
		if soloEnabled and choices[1].Choice == "Solo" then
			return "Solo"
		end
		return "Waiting"
	end

	if playerCount < minMultiplayerPlayers then
		return "Waiting"
	end

	for _, item in choices do
		if item.Choice ~= "Multiplayer" then
			return "Waiting"
		end
	end
	return "Multiplayer"
end

function ModeRules.CanStart(
	choices: { Choice },
	playerCount: number,
	minMultiplayerPlayers: number,
	soloEnabled: boolean
): boolean
	return ModeRules.Resolve(choices, playerCount, minMultiplayerPlayers, soloEnabled) ~= "Waiting"
end

function ModeRules.ReadyLabel(mode: string, counts: Counts, required: number): string
	if mode == "Solo" then
		return "SOLO · AI stalker is coming"
	end
	if mode == "Multiplayer" then
		return `MULTIPLAYER · {counts.Multiplayer}/{required} ready`
	end
	if counts.Unchosen > 0 then
		return `WAITING · {counts.Unchosen} player(s) still choosing`
	end
	return `WAITING FOR PLAYERS · {counts.Multiplayer}/{required}`
end

return ModeRules
