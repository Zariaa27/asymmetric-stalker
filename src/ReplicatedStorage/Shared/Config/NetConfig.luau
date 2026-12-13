--!strict

local NetConfig = {
	-- Per-player nonce cache: enough for a full round of purchases plus gadgets.
	NonceCapacity = 128,
	NonceTtlSeconds = 60,
}

return table.freeze(NetConfig)
