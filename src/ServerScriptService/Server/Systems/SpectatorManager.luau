--!strict

local SpectatorManager = {}

export type SpectatorState = {
	Spectating: { [Player]: boolean },
}

function SpectatorManager.new(): SpectatorState
	return {
		Spectating = {} :: { [Player]: boolean },
	}
end

function SpectatorManager.Enter(state: SpectatorState, player: Player): boolean
	if state.Spectating[player] then
		return false
	end
	state.Spectating[player] = true
	local character = player.Character
	if character ~= nil then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil then
			humanoid:SetAttribute("AsymmetricStalkerSpectator", true)
			humanoid.WalkSpeed = 0
			humanoid.JumpPower = 0
		end
	end
	return true
end

function SpectatorManager.Exit(state: SpectatorState, player: Player)
	state.Spectating[player] = nil
	local character = player.Character
	if character ~= nil then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil then
			humanoid:SetAttribute("AsymmetricStalkerSpectator", nil)
		end
	end
end

function SpectatorManager.IsSpectating(state: SpectatorState, player: Player): boolean
	return state.Spectating[player] == true
end

return SpectatorManager
