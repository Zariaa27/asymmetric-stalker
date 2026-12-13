--!strict

return function(h: any)
	local Validators = require("../../src/ReplicatedStorage/Shared/Net/Validators")

	h:Test("IsString enforces type and length", function()
		assert(Validators.IsString("abc"), "non-empty string should pass")
		assert(not Validators.IsString(""), "empty string should fail")
		assert(not Validators.IsString(123), "number should fail")
		assert(Validators.IsString("abc", 3), "exact max length should pass")
		assert(not Validators.IsString("abcd", 3), "over max length should fail")
	end)

	h:Test("IsFiniteNumber rejects infinities and non-numbers", function()
		assert(Validators.IsFiniteNumber(1), "1 should pass")
		assert(Validators.IsFiniteNumber(-1.5), "-1.5 should pass")
		assert(not Validators.IsFiniteNumber(math.huge), "infinity should fail")
		assert(not Validators.IsFiniteNumber(-math.huge), "negative infinity should fail")
		assert(not Validators.IsFiniteNumber("1"), "string should fail")
		assert(not Validators.IsFiniteNumber(nil), "nil should fail")
	end)

	h:Test("IsIntegerInRange enforces integers and bounds", function()
		assert(Validators.IsIntegerInRange(1, 1, 10), "1 should pass")
		assert(not Validators.IsIntegerInRange(1.5, 1, 10), "1.5 should fail")
		assert(not Validators.IsIntegerInRange(0, 1, 10), "0 should fail")
		assert(not Validators.IsIntegerInRange(11, 1, 10), "11 should fail")
	end)

	h:Test("IsEnum only accepts allowlisted strings", function()
		local allowed = { Red = true, Blue = true }
		assert(Validators.IsEnum("Red", allowed), "listed value should pass")
		assert(not Validators.IsEnum("Green", allowed), "unlisted value should fail")
		assert(not Validators.IsEnum(1, allowed), "non-string should fail")
	end)

	h:Test("IsTableShape requires exact keys and types", function()
		local spec = {
			mapId = function(value: any): boolean
				return Validators.IsString(value, 32)
			end,
		}

		assert(Validators.IsTableShape({ mapId = "map-1" }, spec), "valid shape should pass")
		assert(not Validators.IsTableShape({}, spec), "missing key should fail")
		assert(not Validators.IsTableShape({ mapId = 1 }, spec), "wrong type should fail")
		assert(
			not Validators.IsTableShape({ mapId = "map-1", extra = true }, spec),
			"extra key should fail"
		)
		assert(not Validators.IsTableShape("map-1", spec), "non-table should fail")
	end)

	h:Test("IsPartialTable allows subsets but rejects unknown keys", function()
		local spec = {
			ShowFps = Validators.IsBoolean,
			MusicVolume = function(value: any): boolean
				return Validators.IsNumberInRange(value, 0, 1)
			end,
		}

		assert(Validators.IsPartialTable({ ShowFps = true }, spec), "subset should pass")
		assert(
			Validators.IsPartialTable({ ShowFps = false, MusicVolume = 0.5 }, spec),
			"full set should pass"
		)
		assert(not Validators.IsPartialTable({}, spec), "empty table should fail")
		assert(not Validators.IsPartialTable({ Unknown = true }, spec), "unknown key should fail")
		assert(not Validators.IsPartialTable({ ShowFps = "yes" }, spec), "wrong type should fail")
	end)

	h:Test("IsNonce accepts bounded integers and strings", function()
		assert(Validators.IsNonce(0), "zero integer should pass")
		assert(Validators.IsNonce(42), "integer should pass")
		assert(not Validators.IsNonce(1.5), "float should fail")
		assert(Validators.IsNonce("abc-123"), "string should pass")
		assert(not Validators.IsNonce(""), "empty string should fail")
		assert(not Validators.IsNonce({}), "table should fail")
	end)

	h:Test("IsVector3Like requires three finite numbers", function()
		assert(Validators.IsVector3Like({ x = 1, y = 2, z = 3 }), "valid vector should pass")
		assert(not Validators.IsVector3Like({ x = 1, y = 2 }), "missing z should fail")
		assert(
			not Validators.IsVector3Like({ x = math.huge, y = 2, z = 3 }),
			"infinite axis should fail"
		)
		assert(not Validators.IsVector3Like("1,2,3"), "non-table should fail")
	end)
end
