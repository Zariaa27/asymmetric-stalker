--!strict

-- M2-02 stalker class tuning.
local StalkerConfig = table.freeze({
	Classes = table.freeze({
		Warden = table.freeze({
			WalkSpeed = 17,
			ChaseSpeed = 19.5,
			SweepRange = 30,
			SweepDuration = 1.2,
			SweepCooldown = 16,
			SnareCount = 3,
		}),
		Stalker = table.freeze({
			WalkSpeed = 17,
			ChaseSpeed = 19.5,
			BloodscentDuration = 3,
			BloodscentCooldown = 18,
			LungeDistance = 32,
			LungeCooldown = 9,
		}),
		Puppeteer = table.freeze({
			WalkSpeed = 17,
			ChaseSpeed = 19.5,
			HoundDuration = 12,
			HoundCooldown = 30,
			EchoCooldown = 15,
		}),
	}),
})

return StalkerConfig
