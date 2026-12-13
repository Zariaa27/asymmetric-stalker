--!strict

local Harness = {}
Harness.__index = Harness

function Harness.new()
	return setmetatable({
		_cases = {},
		_passed = 0,
		_failed = 0,
	}, Harness)
end

function Harness:Test(name: string, fn: () -> ())
	table.insert(self._cases, { name = name, fn = fn })
end

function Harness:Run(): number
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
