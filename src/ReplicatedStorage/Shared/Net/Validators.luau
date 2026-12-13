--!strict

-- Pure payload validators. No Roblox APIs so they can be unit-tested in Lune.
local Validators = {}

local DEFAULT_MAX_STRING = 64
local MAX_TABLE_KEYS = 10

function Validators.IsString(value: any, maxLength: number?): boolean
	local limit = maxLength or DEFAULT_MAX_STRING
	return type(value) == "string" and #value > 0 and #value <= limit
end

function Validators.IsFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Validators.IsNumberInRange(value: any, min: number, max: number): boolean
	if not Validators.IsFiniteNumber(value) then
		return false
	end
	return value >= min and value <= max
end

function Validators.IsIntegerInRange(value: any, min: number, max: number): boolean
	if not Validators.IsFiniteNumber(value) then
		return false
	end
	if value ~= math.floor(value) then
		return false
	end
	return value >= min and value <= max
end

function Validators.IsBoolean(value: any): boolean
	return type(value) == "boolean"
end

function Validators.IsEnum(value: any, allowed: { [string]: true }): boolean
	return type(value) == "string" and allowed[value] == true
end

function Validators.IsNonce(value: any): boolean
	if type(value) == "number" then
		return Validators.IsIntegerInRange(value, 0, 2 ^ 53)
	end
	return Validators.IsString(value, 64)
end

function Validators.IsPresent(value: any): boolean
	return value ~= nil
end

function Validators.IsVector3Like(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	return Validators.IsFiniteNumber(value.x)
		and Validators.IsFiniteNumber(value.y)
		and Validators.IsFiniteNumber(value.z)
end

-- Requires every key in `spec` to be present, no extra keys, and no more than maxKeys.
function Validators.IsTableShape(
	value: any,
	spec: { [string]: (any) -> boolean },
	maxKeys: number?
): boolean
	if type(value) ~= "table" then
		return false
	end

	local count = 0
	for key, field in value do
		local check = spec[key]
		if check == nil or not check(field) then
			return false
		end
		count += 1
	end

	for key in spec do
		if value[key] == nil then
			return false
		end
	end

	return count > 0 and count <= (maxKeys or MAX_TABLE_KEYS)
end

-- Requires at least one key, every key in `spec`, and no unknown keys.
function Validators.IsPartialTable(
	value: any,
	spec: { [string]: (any) -> boolean },
	maxKeys: number?
): boolean
	if type(value) ~= "table" then
		return false
	end

	local count = 0
	for key, field in value do
		local check = spec[key]
		if check == nil or not check(field) then
			return false
		end
		count += 1
	end

	return count > 0 and count <= (maxKeys or MAX_TABLE_KEYS)
end

return Validators
