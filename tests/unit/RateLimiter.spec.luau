--!strict

return function(h: any)
	local RateLimiter = require("../../src/ReplicatedStorage/Shared/Util/RateLimiter")

	h:Test("burst allows N calls then denies", function()
		local now = 0
		local limiter = RateLimiter.new({ Rate = 1, Burst = 2 }, function()
			return now
		end)

		assert(limiter:Allow("p1"), "call 1 should pass")
		assert(limiter:Allow("p1"), "call 2 should pass")
		assert(not limiter:Allow("p1"), "call 3 should be limited")
	end)

	h:Test("tokens refill at the configured rate", function()
		local now = 0
		local limiter = RateLimiter.new({ Rate = 2, Burst = 2 }, function()
			return now
		end)

		assert(limiter:Allow("p1"), "call 1 should pass")
		assert(limiter:Allow("p1"), "call 2 should pass")
		assert(not limiter:Allow("p1"), "call 3 should be limited")

		now = 0.25
		assert(not limiter:Allow("p1"), "0.5 tokens is not enough")

		now = 0.5
		assert(limiter:Allow("p1"), "1.0 token should allow one call")
		assert(not limiter:Allow("p1"), "bucket should be empty again")
	end)

	h:Test("buckets are isolated per key", function()
		local now = 0
		local limiter = RateLimiter.new({ Rate = 1, Burst = 1 }, function()
			return now
		end)

		assert(limiter:Allow("a"), "a should pass")
		assert(not limiter:Allow("a"), "a should be limited")
		assert(limiter:Allow("b"), "b has its own bucket")
	end)

	h:Test("cost above burst is always denied", function()
		local limiter = RateLimiter.new({ Rate = 1, Burst = 2 }, function()
			return 0
		end)

		assert(not limiter:Allow("p1", 3), "cost 3 exceeds burst 2")
		assert(not limiter:Allow("p1", 0), "zero cost is invalid")
		assert(limiter:Allow("p1", 2), "cost 2 fits inside burst 2")
	end)

	h:Test("reset restores the full burst", function()
		local limiter = RateLimiter.new({ Rate = 1, Burst = 1 }, function()
			return 0
		end)

		assert(limiter:Allow("p1"), "first call should pass")
		assert(not limiter:Allow("p1"), "second call should be limited")
		limiter:Reset("p1")
		assert(limiter:Allow("p1"), "reset should restore tokens")
	end)

	h:Test("cleanup removes idle buckets", function()
		local now = 0
		local limiter = RateLimiter.new({ Rate = 1, Burst = 1 }, function()
			return now
		end)

		assert(limiter:Allow("p1"), "first call should pass")
		assert(limiter:Count() == 1, "one bucket should exist")

		now = 100
		local removed = limiter:Cleanup(10)
		assert(removed == 1, "one bucket should be removed")
		assert(limiter:Count() == 0, "no buckets should remain")
	end)
end
