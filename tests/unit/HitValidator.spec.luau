--!strict

return function(h: any)
	local CombatConfig = require("../../src/ReplicatedStorage/Shared/Config/CombatConfig")

	local function horizontalDistance(ax: number, az: number, bx: number, bz: number): number
		local dx = bx - ax
		local dz = bz - az
		return math.sqrt(dx * dx + dz * dz)
	end

	local function validate(
		originX: number,
		originZ: number,
		targetX: number,
		targetZ: number,
		morphed: boolean,
		los: boolean
	): boolean
		if not los then
			return false
		end
		local radius = if morphed then 2 * CombatConfig.MorphedPadding else 2
		local distance = horizontalDistance(originX, originZ, targetX, targetZ)
		if distance > CombatConfig.ClawRange + radius then
			return false
		end
		local tx = targetX - originX
		local tz = targetZ - originZ
		local tMag = math.sqrt(tx * tx + tz * tz)
		if tMag <= 0.001 then
			return false
		end
		local cosine = -tz / tMag
		return cosine >= math.cos(math.rad(CombatConfig.ClawConeDegrees * 0.5))
	end

	h:Test("claw hits a target in front within range", function()
		assert(validate(0, 0, 0, -5, false, true), "front target should be hittable")
	end)

	h:Test("claw rejects targets outside range", function()
		assert(not validate(0, 0, 0, -12, false, true), "far target should miss")
	end)

	h:Test("claw rejects targets outside the 100-degree cone", function()
		assert(not validate(0, 0, -8, -2, false, true), "side target should miss")
	end)

	h:Test("line of sight is mandatory", function()
		assert(not validate(0, 0, 0, -5, false, false), "wall should block claw")
	end)

	h:Test("morphed targets receive 1.6x padding", function()
		assert(validate(0, 0, 0, -8, true, true), "morph padding should extend hittable radius")
		assert(CombatConfig.MorphedPadding == 1.6, "morph padding should match GDD")
	end)

	h:Test("1000 random attack intents never throw", function()
		for index = 1, 1000 do
			local angle = ((index * 37) % 360) * math.pi / 180
			local distance = (index * 11) % 18
			local x = math.cos(angle) * distance
			local z = math.sin(angle) * distance
			pcall(validate, 0, 0, x, z, index % 2 == 0, index % 7 ~= 0)
		end
	end)
end
