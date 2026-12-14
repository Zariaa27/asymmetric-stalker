--!strict

local SpectatorFollow = {}

function SpectatorFollow.SelectTarget(spectatorUserId: number, aliveUserIds: { number }): number?
	if #aliveUserIds == 0 then
		return nil
	end
	local index = (spectatorUserId % #aliveUserIds) + 1
	return aliveUserIds[index]
end

function SpectatorFollow.NextTarget(currentUserId: number?, aliveUserIds: { number }): number?
	if #aliveUserIds == 0 then
		return nil
	end
	if currentUserId == nil then
		return aliveUserIds[1]
	end
	for index, userId in aliveUserIds do
		if userId == currentUserId then
			return aliveUserIds[(index % #aliveUserIds) + 1]
		end
	end
	return aliveUserIds[1]
end

return SpectatorFollow
