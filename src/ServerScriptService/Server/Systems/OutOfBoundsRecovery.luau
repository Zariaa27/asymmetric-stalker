--!strict

export type Bounds = {
	Min: Vector3,
	Max: Vector3,
	SafeSamples: { Vector3 }?,
}

export type RecoveryState = {
	GracedAt: { [Player]: number? },
	Recoveries: { [Player]: number },
}

local OutOfBoundsRecovery = {}

export type Point3 = { X: number, Y: number, Z: number }

function OutOfBoundsRecovery.FromPoint(point: Point3): Vector3
	return Vector3.new(point.X, point.Y, point.Z)
end

function OutOfBoundsRecovery.new(): RecoveryState
	local state: RecoveryState = {
		GracedAt = {} :: { [Player]: number? },
		Recoveries = {} :: { [Player]: number },
	}
	return state
end

function OutOfBoundsRecovery.MarkGrace(state: RecoveryState, player: Player, now: number)
	state.GracedAt[player] = now
end

function OutOfBoundsRecovery.ClearGrace(state: RecoveryState, player: Player)
	state.GracedAt[player] = nil
end

function OutOfBoundsRecovery.GetGrace(state: RecoveryState, player: Player): number?
	return state.GracedAt[player]
end

function OutOfBoundsRecovery.IncrementRecovery(state: RecoveryState, player: Player): number
	local count: number = state.Recoveries[player] or 0
	count += 1
	state.Recoveries[player] = count
	return count
end

function OutOfBoundsRecovery.Inside(position: Vector3, bounds: Bounds): boolean
	return position.X >= bounds.Min.X
		and position.X <= bounds.Max.X
		and position.Y >= bounds.Min.Y
		and position.Y <= bounds.Max.Y
		and position.Z >= bounds.Min.Z
		and position.Z <= bounds.Max.Z
end

function OutOfBoundsRecovery.NearestSafe(
	position: Vector3,
	bounds: Bounds,
	fallback: Vector3
): Vector3
	local samples = bounds.SafeSamples
	if samples == nil or #samples == 0 then
		return fallback
	end
	local nearest = samples[1]
	local nearestDistance = (nearest - position).Magnitude
	for index = 2, #samples do
		local distance = (samples[index] - position).Magnitude
		if distance < nearestDistance then
			nearest = samples[index]
			nearestDistance = distance
		end
	end
	return nearest
end

function OutOfBoundsRecovery.Recover(player: Player, target: Vector3)
	local character = player.Character
	if character == nil then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(CFrame.new(target + Vector3.new(0, 3, 0)))
end

return OutOfBoundsRecovery
