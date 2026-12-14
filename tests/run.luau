--!strict

local Harness = require("./harness")

local h = Harness.new()

require("./unit/Config.spec")(h)
require("./unit/RateLimiter.spec")(h)
require("./unit/NonceCache.spec")(h)
require("./unit/Validators.spec")(h)
require("./unit/Fuzz.spec")(h)
require("./unit/ProfileSanitizer.spec")(h)
require("./unit/ProfileMigration.spec")(h)
require("./unit/StateMachine.spec")(h)
require("./unit/Scheduler.spec")(h)
require("./unit/RoundDirector.spec")(h)
require("./unit/RoleAllocator.spec")(h)
require("./unit/MapCatalog.spec")(h)
require("./unit/HitValidator.spec")(h)
require("./unit/CombatSpectator.spec")(h)
require("./unit/PayoutCalculator.spec")(h)
require("./unit/MobileHud.spec")(h)
require("./unit/HiderClassRules.spec")(h)
require("./unit/StalkerClassRules.spec")(h)
require("./unit/M2Rules.spec")(h)
require("./unit/VoteRules.spec")(h)
require("./unit/PityMeter.spec")(h)
require("./unit/AbilityRules.spec")(h)
require("./unit/NoiseService.spec")(h)
require("./unit/ZoneRules.spec")(h)
require("./unit/HunterReassignment.spec")(h)
require("./unit/M2AntiCheat.spec")(h)
require("./unit/EconomyLedger.spec")(h)

local failures = h:Run()
if failures > 0 then
	error(`{failures} test(s) failed`)
end
