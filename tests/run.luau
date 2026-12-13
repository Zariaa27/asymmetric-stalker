--!strict

-- Minimal Lune test runner. Replaced by the full suite as modules land.
local failures = 0
local total = 0

local function test(name: string, fn: () -> ())
	total += 1
	local ok, err = pcall(fn)
	if ok then
		print(`PASS {name}`)
	else
		failures += 1
		print(`FAIL {name}: {err}`)
	end
end

test("arithmetic works", function()
	assert(1 + 1 == 2, "math is broken")
end)

test("game config loads and is frozen", function()
	local Config = require("../src/ReplicatedStorage/Shared/GameConfig")
	assert(Config.MinPlayersToStart == 4, "unexpected MinPlayersToStart")
	assert(Config.MaxPlayers == 12, "unexpected MaxPlayers")
	assert(table.isfrozen(Config), "config should be frozen")
end)

if failures > 0 then
	error(`{failures} of {total} tests failed`)
end

print(`All {total} tests passed`)
