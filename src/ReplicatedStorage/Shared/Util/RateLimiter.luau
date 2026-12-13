--!strict

export type Config = {
	Rate: number,
	Burst: number,
}

type Bucket = {
	Tokens: number,
	LastRefill: number,
}

export type RateLimiter = {
	_config: Config,
	_clock: () -> number,
	_buckets: { [string]: Bucket },
	Allow: (self: RateLimiter, key: string, cost: number?) -> boolean,
	GetTokens: (self: RateLimiter, key: string) -> number,
	Reset: (self: RateLimiter, key: string) -> (),
	Cleanup: (self: RateLimiter, maxIdleSeconds: number) -> number,
	Count: (self: RateLimiter) -> number,
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new(config: Config, clock: (() -> number)?): RateLimiter
	assert(config.Rate > 0, "RateLimiter.Rate must be positive")
	assert(config.Burst >= 1, "RateLimiter.Burst must be at least 1")

	return setmetatable({
		_config = config,
		_clock = clock or os.clock,
		_buckets = {},
	}, RateLimiter) :: RateLimiter
end

function RateLimiter.Allow(self: RateLimiter, key: string, cost: number?): boolean
	local charge = cost or 1
	if charge <= 0 or charge > self._config.Burst then
		return false
	end

	local now = self._clock()
	local bucket = self._buckets[key]
	if bucket == nil then
		bucket = { Tokens = self._config.Burst, LastRefill = now }
		self._buckets[key] = bucket
	end

	local elapsed = now - bucket.LastRefill
	if elapsed > 0 then
		bucket.Tokens = math.min(self._config.Burst, bucket.Tokens + elapsed * self._config.Rate)
		bucket.LastRefill = now
	end

	if bucket.Tokens >= charge then
		bucket.Tokens -= charge
		return true
	end

	return false
end

function RateLimiter.GetTokens(self: RateLimiter, key: string): number
	local bucket = self._buckets[key]
	if bucket == nil then
		return self._config.Burst
	end

	local elapsed = self._clock() - bucket.LastRefill
	local tokens = bucket.Tokens + math.max(0, elapsed) * self._config.Rate
	return math.min(self._config.Burst, tokens)
end

function RateLimiter.Reset(self: RateLimiter, key: string)
	self._buckets[key] = nil
end

function RateLimiter.Cleanup(self: RateLimiter, maxIdleSeconds: number): number
	local now = self._clock()
	local removed = 0

	for key, bucket in self._buckets do
		if now - bucket.LastRefill > maxIdleSeconds then
			self._buckets[key] = nil
			removed += 1
		end
	end

	return removed
end

function RateLimiter.Count(self: RateLimiter): number
	local count = 0
	for _ in self._buckets do
		count += 1
	end
	return count
end

return RateLimiter
