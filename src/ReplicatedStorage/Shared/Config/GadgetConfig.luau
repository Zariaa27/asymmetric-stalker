--!strict

-- M2-03 server-owned gadget tuning.
local GadgetConfig = table.freeze({
	Decoy = table.freeze({ Radius = 25, Life = 20, Cooldown = 35, MaxActive = 1 }),
	Flashbang = table.freeze({
		Range = 30,
		Duration = 1.6,
		Whiteout = 1.2,
		Cooldown = 45,
		PerRound = 2,
	}),
	Smoke = table.freeze({ Life = 6, Radius = 12, Cooldown = 30, PerRound = 2, MaxActive = 2 }),
	Snare = table.freeze({ Range = 30, RootDuration = 1.2, Cooldown = 45, PerRound = 1 }),
	Kinds = table.freeze({ Decoy = true, Flashbang = true, Smoke = true, Snare = true }),
})

return GadgetConfig
