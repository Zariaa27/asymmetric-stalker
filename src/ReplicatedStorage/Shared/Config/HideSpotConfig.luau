--!strict

-- Hiding-spot tuning. Kept in Shared so map decor, the server interaction, and
-- client prompts all agree on one shape and one reach distance.

local depth = 3.4

local HideSpotConfig = {
	-- Container shell.
	Width = 4,
	Height = 6,
	Depth = depth,
	WallThickness = 0.3,

	-- Door animation.
	DoorOpenDegrees = -108,
	DoorTweenSeconds = 0.32,

	-- Interaction.
	MaxActivationDistance = 9,
	HoldDuration = 0,

	-- Character placement relative to the spot origin (CFrame.lookAt faces -Z).
	HideOffset = Vector3.new(0, 2.55, 0.15),
	ExitOffset = Vector3.new(0, 3.1, -(depth / 2 + 1.8)),

	-- The four corner spots share one footprint.
	CornerOffset = 31,
}

return table.freeze(HideSpotConfig)
