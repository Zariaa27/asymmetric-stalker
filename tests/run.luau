--!strict

local Harness = require("./harness")

local h = Harness.new()

require("./unit/Config.spec")(h)
require("./unit/RateLimiter.spec")(h)
require("./unit/NonceCache.spec")(h)
require("./unit/Validators.spec")(h)
require("./unit/Fuzz.spec")(h)

local failures = h:Run()
if failures > 0 then
	error(`{failures} test(s) failed`)
end
