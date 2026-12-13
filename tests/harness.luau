--!strict

export type Harness = {
	_cases: { { name: string, fn: () -> () } },
	_passed: number,
	_failed: number,
	Test: (self: Harness, name: string, fn: () -> ()) -> (),
	Run: (self: Harness) -> number,
}

local Harness = {}
Harness.__index = Harness

function Harness.new(): Harness
	return setmetatable({
		_cases = {},
		_passed = 0,
		_failed = 0,
	}, Harness) :: Harness
end

function Harness.Test(self: Harness, name: string, fn: () -> ())
	table.insert(self._cases, { name = name, fn = fn })
end

function Harness.Run(self: Harness): number
	for _, case in self._cases do
		local ok, err = pcall(case.fn)
		if ok then
			self._passed += 1
			print(`PASS {case.name}`)
		else
			self._failed += 1
			print(`FAIL {case.name}: {err}`)
		end
	end

	print(`{self._passed} passed, {self._failed} failed`)
	return self._failed
end

return Harness
