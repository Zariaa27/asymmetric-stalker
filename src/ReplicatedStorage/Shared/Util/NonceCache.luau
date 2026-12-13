--!strict

-- Bounded, per-player nonce cache for at-most-once mutating requests.
-- Entries expire after `ttlSeconds`; capacity evicts oldest-first.
export type NonceCache = {
	_capacity: number,
	_ttl: number,
	_clock: () -> number,
	_entries: { [string]: number },
	_order: { string },
	_head: number,
	_count: number,
	_EvictExpired: (self: NonceCache, now: number) -> (),
	_DropOldest: (self: NonceCache) -> (),
	Accept: (self: NonceCache, key: string | number, nonce: string | number) -> boolean,
	Count: (self: NonceCache) -> number,
	Clear: (self: NonceCache) -> (),
}

local NonceCache = {}
NonceCache.__index = NonceCache

function NonceCache.new(capacity: number, ttlSeconds: number, clock: (() -> number)?): NonceCache
	assert(capacity > 0, "NonceCache.capacity must be positive")
	assert(ttlSeconds > 0, "NonceCache.ttlSeconds must be positive")

	return setmetatable({
		_capacity = capacity,
		_ttl = ttlSeconds,
		_clock = clock or os.clock,
		_entries = {},
		_order = {},
		_head = 1,
		_count = 0,
	}, NonceCache) :: NonceCache
end

function NonceCache._EvictExpired(self: NonceCache, now: number)
	while self._head <= #self._order do
		local key = self._order[self._head]
		local expiry = self._entries[key]

		if expiry == nil then
			self._head += 1
			continue
		end

		if expiry > now then
			break
		end

		self._entries[key] = nil
		self._count -= 1
		self._head += 1
	end

	if self._head > 256 and self._head > #self._order / 2 then
		local compacted = table.create(#self._order - self._head + 1) :: { string }
		for index = self._head, #self._order do
			table.insert(compacted, self._order[index])
		end
		self._order = compacted
		self._head = 1
	end
end

function NonceCache._DropOldest(self: NonceCache)
	while self._head <= #self._order do
		local key = self._order[self._head]
		self._head += 1

		if self._entries[key] ~= nil then
			self._entries[key] = nil
			self._count -= 1
			return
		end
	end
end

function NonceCache.Accept(self: NonceCache, key: string | number, nonce: string | number): boolean
	local now = self._clock()
	self:_EvictExpired(now)

	local composite = tostring(key) .. ":" .. tostring(nonce)
	if self._entries[composite] ~= nil then
		return false
	end

	while self._count >= self._capacity do
		self:_DropOldest()
	end

	self._entries[composite] = now + self._ttl
	table.insert(self._order, composite)
	self._count += 1
	return true
end

function NonceCache.Count(self: NonceCache): number
	return self._count
end

function NonceCache.Clear(self: NonceCache)
	self._entries = {}
	self._order = {}
	self._head = 1
	self._count = 0
end

return NonceCache
