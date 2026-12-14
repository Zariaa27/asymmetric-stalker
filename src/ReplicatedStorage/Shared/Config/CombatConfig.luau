--!strict

-- Server-owned hunter claw combat tuning.
local CombatConfig = table.freeze({
	ClawDamage = 55,
	ClawRange = 7,
	ClawConeDegrees = 100,
	WindupSeconds = 0.18,
	CooldownSeconds = 0.6,
	IFrameSeconds = 0.8,
	MorphedPadding = 1.6,
	MaxHealth = 100,
	StunSeconds = 0,
})

return CombatConfig
