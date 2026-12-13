--!strict

return function(h: any)
	local NonceCache = require("../../src/ReplicatedStorage/Shared/Util/NonceCache")

	h:Test("first nonce is accepted and duplicates are rejected", function()
		local cache = NonceCache.new(8, 60, function()
			return 0
		end)

		assert(cache:Accept(1, "a"), "first use should pass")
		assert(not cache:Accept(1, "a"), "duplicate should be rejected")
	end)

	h:Test("nonces are isolated per player", function()
		local cache = NonceCache.new(8, 60, function()
			return 0
		end)

		assert(cache:Accept(1, "a"), "player 1 should pass")
		assert(cache:Accept(2, "a"), "player 2 can use the same nonce")
		assert(not cache:Accept(2, "a"), "player 2 duplicate should be rejected")
	end)

	h:Test("expired nonces can be reused", function()
		local now = 100
		local cache = NonceCache.new(8, 10, function()
			return now
		end)

		assert(cache:Accept(1, "a"), "first use should pass")
		now = 111
		assert(cache:Accept(1, "a"), "expired nonce should be reusable")
	end)

	h:Test("capacity evicts the oldest entry", function()
		local cache = NonceCache.new(2, 60, function()
			return 0
		end)

		assert(cache:Accept(1, "a"), "first insert should pass")
		assert(cache:Accept(2, "a"), "second insert should pass")
		assert(cache:Count() == 2, "cache should be full")
		assert(cache:Accept(3, "a"), "third insert evicts the oldest")
		assert(cache:Count() == 2, "cache should stay at capacity")
		assert(cache:Accept(1, "a"), "evicted nonce is accepted again")
	end)

	h:Test("clear empties the cache", function()
		local cache = NonceCache.new(4, 60, function()
			return 0
		end)

		assert(cache:Accept(1, "a"), "insert should pass")
		cache:Clear()
		assert(cache:Count() == 0, "cache should be empty")
		assert(cache:Accept(1, "a"), "nonce can be used after clear")
	end)
end
