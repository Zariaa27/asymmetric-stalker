--!strict

-- Fuzz: validators must always return a boolean and never throw, regardless of input.
return function(h: any)
	local Validators = require("../../src/ReplicatedStorage/Shared/Net/Validators")

	local function randomValue(depth: number): any
		local kind = math.random(1, 7)
		if kind == 1 then
			return nil
		elseif kind == 2 then
			return math.random() < 0.5
		elseif kind == 3 then
			return (math.random() - 0.5) * 1e6
		elseif kind == 4 then
			return math.random(0, 1000)
		elseif kind == 5 then
			return string.rep("x", math.random(0, 80))
		elseif kind == 6 then
			return math.huge
		end

		if depth <= 0 then
			return nil
		end

		local value = {}
		for index = 1, math.random(0, 12) do
			value["k" .. index] = randomValue(depth - 1)
		end
		return value
	end

	h:Test("validators survive 1,000 random payloads", function()
		math.randomseed(20261213)

		local spec = {
			mapId = function(value: any): boolean
				return Validators.IsString(value, 32)
			end,
			qty = function(value: any): boolean
				return Validators.IsIntegerInRange(value, 1, 10)
			end,
		}

		for index = 1, 1000 do
			local value = randomValue(2)
			local ok, err = pcall(function()
				Validators.IsString(value)
				Validators.IsFiniteNumber(value)
				Validators.IsIntegerInRange(value, 0, 100)
				Validators.IsNumberInRange(value, -1, 1)
				Validators.IsBoolean(value)
				Validators.IsEnum(value, { A = true, B = true })
				Validators.IsNonce(value)
				Validators.IsPresent(value)
				Validators.IsVector3Like(value)
				Validators.IsTableShape(value, spec)
				Validators.IsPartialTable(value, spec)
			end)

			assert(ok, `validator threw on iteration {index}: {err}`)
		end
	end)

	h:Test("rate limiter survives random costs and keys", function()
		math.randomseed(99)
		local RateLimiter = require("../../src/ReplicatedStorage/Shared/Util/RateLimiter")
		local limiter = RateLimiter.new({ Rate = 5, Burst = 10 }, function()
			return math.random() * 100
		end)

		for index = 1, 1000 do
			local key = "p" .. math.random(1, 20)
			local cost = math.random() * 12
			local ok, err = pcall(function()
				limiter:Allow(key, cost)
			end)
			assert(ok, `rate limiter threw on iteration {index}: {err}`)
		end
	end)
end
