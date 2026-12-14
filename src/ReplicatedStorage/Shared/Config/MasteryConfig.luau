--!strict

local MasteryConfig = table.freeze({
	MaxLevel = 20,
	UnlockLevels = table.freeze({ 5, 10, 15, 20 }),
	XPPerRound = 100,
	XPPerElimination = 25,
	XPPerEscape = 50,
})

return MasteryConfig
